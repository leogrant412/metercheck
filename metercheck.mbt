///|
/// A reading represents the mean imported power over one interval in kW.
#derive(Debug, ToJson)
pub struct Reading {
  line : Int32
  minute : Int64
  kw : Double?
}

///|
#derive(Debug, ToJson)
pub struct Finding {
  line : Int32
  minute : Int64?
  code : String
  detail : String
  observed_kw : Double?
  baseline_kw : Double?
  threshold_kw : Double?
}

///|
#derive(Debug, ToJson)
pub struct Report {
  interval_minutes : Int32
  training_rows : Int32
  observed_rows : Int32
  missing_intervals : Int64
  evaluated_rows : Int32
  normal_rows : Int32
  abnormal_rows : Int32
  insufficient_baseline_rows : Int32
  findings : Array[Finding]
}

///|
fn diagnostic(
  line : Int32,
  minute : Int64?,
  code : String,
  detail : String,
) -> Finding {
  {
    line,
    minute,
    code,
    detail,
    observed_kw: None,
    baseline_kw: None,
    threshold_kw: None,
  }
}

///|
/// Strict two-column CSV: epoch_minute,kw; empty kW is missing, not zero.
fn parse_csv(
  input : String,
  interval : Int32,
  findings : Array[Finding],
) -> Array[Reading] raise {
  let rows = []
  let mut index = 0
  for raw in input.split("\n") {
    index += 1
    let line = raw.trim()
    if index == 1 {
      if line != "epoch_minute,kw" {
        fail("CSV header must be epoch_minute,kw")
      }
      continue
    }
    if line == "" {
      continue
    }
    match line.split_once(",") {
      Some((stamp, power)) => {
        let minute = Some(@string.parse_int64(stamp.trim(), radix=10)) catch {
          _ => None
        }
        match minute {
          None =>
            findings.push(
              diagnostic(
                index,
                None,
                "invalid_timestamp",
                "Timestamp must be non-negative epoch minutes",
              ),
            )
          Some(m) => {
            if m < 0L || m > 100000000000L || m % interval.to_int64() != 0L {
              findings.push(
                diagnostic(
                  index,
                  Some(m),
                  "misaligned_timestamp",
                  "Timestamp must align to interval grid",
                ),
              )
              continue
            }
            let p = power.trim()
            let kw = if p == "" {
              None
            } else {
              Some(@string.parse_double(p)) catch {
                _ => None
              }
            }
            match kw {
              Some(v) =>
                if v.is_nan() || v.is_inf() || v < 0.0 || v > 1000000.0 {
                  findings.push(
                    diagnostic(
                      index,
                      Some(m),
                      "invalid_power",
                      "Expected finite imported kW from 0 to 1,000,000",
                    ),
                  )
                  rows.push({ line: index, minute: m, kw: None, })
                } else {
                  rows.push({ line: index, minute: m, kw: Some(v), })
                }
              None => {
                let code = if p == "" {
                  "missing_power"
                } else {
                  "invalid_power"
                }
                findings.push(
                  diagnostic(
                    index,
                    Some(m),
                    code,
                    "Power reading is unavailable",
                  ),
                )
                rows.push({ line: index, minute: m, kw: None, })
              }
            }
          }
        }
      }
      None =>
        findings.push(
          diagnostic(
            index,
            None,
            "malformed_row",
            "Expected two comma-separated columns",
          ),
        )
    }
  }
  if index == 0 {
    fail("Missing header")
  }
  rows
}

///|
fn max_double(a : Double, b : Double) -> Double {
  if a >= b {
    a
  } else {
    b
  }
}

///|
/// Median of an independent copy.
fn median(values : Array[Double]) -> Double {
  let sorted = values.copy()
  sorted.sort()
  let n = sorted.length()
  if n % 2 == 1 {
    sorted[n / 2]
  } else {
    (sorted[n / 2 - 1] + sorted[n / 2]) / 2.0
  }
}

///|
fn slot(minute : Int64, interval : Int32) -> Int32 {
  (minute % 1440L / interval.to_int64()).to_int()
}

///|
/// Train only on earlier data; missing and disordered rows never enter baseline.
pub fn audit_csv(
  training : String,
  observations : String,
  interval~ : Int32 = 15,
  minimum_history~ : Int32 = 3,
  floor_kw~ : Double = 0.5,
  relative~ : Double = 0.35,
) -> Report raise {
  if interval <= 0 || 1440 % interval != 0 {
    fail("interval must divide 1440")
  }
  if minimum_history < 2 ||
    floor_kw <= 0.0 ||
    floor_kw.is_nan() ||
    floor_kw.is_inf() ||
    relative < 0.0 ||
    relative.is_nan() ||
    relative.is_inf() {
    fail("invalid baseline configuration")
  }
  let training_findings = []
  let history = parse_csv(training, interval, training_findings)
  if history.length() == 0 {
    fail("training file has no usable timestamps")
  }
  if training_findings.length() > 0 {
    fail("training file must contain valid, nonmissing rows")
  }
  let bucket : Map[Int32, Array[Double]] = Map([])
  let mut last_training = -1L
  for row in history {
    if row.minute <= last_training {
      fail("training timestamps must be strictly increasing")
    }
    last_training = row.minute
    match row.kw {
      Some(v) => {
        let key = slot(row.minute, interval)
        match bucket.get(key) {
          Some(values) => values.push(v)
          None => bucket[key] = [v]
        }
      }
      None => ()
    }
  }
  let findings = []
  let readings = parse_csv(observations, interval, findings)
  if readings.length() == 0 {
    fail("observations contain no usable timestamps")
  }
  let mut previous = -1L
  let mut missing_intervals = 0L
  let mut evaluated_rows = 0
  let mut normal_rows = 0
  let mut abnormal_rows = 0
  let mut insufficient_baseline_rows = 0
  for row in readings {
    if row.minute <= last_training {
      fail("training and observations overlap")
    }
    if row.minute == previous {
      findings.push(
        diagnostic(
          row.line,
          Some(row.minute),
          "duplicate_timestamp",
          "Duplicate interval ignored",
        ),
      )
      continue
    }
    if row.minute < previous {
      findings.push(
        diagnostic(
          row.line,
          Some(row.minute),
          "out_of_order",
          "Out-of-order interval ignored; chronological input required",
        ),
      )
      continue
    }
    if previous >= 0L {
      let gap = (row.minute - previous) / interval.to_int64() - 1L
      if gap > 0L {
        missing_intervals += gap
        findings.push(
          diagnostic(
            row.line,
            Some(row.minute),
            "missing_intervals",
            "\{gap} preceding intervals missing; investigate communication",
          ),
        )
      }
    }
    previous = row.minute
    match row.kw {
      None => ()
      Some(v) =>
        match bucket.get(slot(row.minute, interval)) {
          Some(values) if values.length() >= minimum_history => {
            let base = median(values)
            let deviations = values.map(fn(x) { (x - base).abs() })
            let mad = median(deviations)
            let tolerance = max_double(
              floor_kw,
              max_double(base * relative, 3.0 * 1.4826 * mad),
            )
            evaluated_rows += 1
            if (v - base).abs() > tolerance {
              abnormal_rows += 1
              let code = if v > base { "high_load" } else { "low_load" }
              findings.push({
                line: row.line,
                minute: Some(row.minute),
                code,
                detail: "Deviation from prior daily slot median; verify operating conditions",
                observed_kw: Some(v),
                baseline_kw: Some(base),
                threshold_kw: Some(tolerance),
              })
            } else {
              normal_rows += 1
            }
          }
          _ => {
            insufficient_baseline_rows += 1
            findings.push(
              diagnostic(
                row.line,
                Some(row.minute),
                "insufficient_baseline",
                "Not enough prior values in this daily slot",
              ),
            )
          }
        }
    }
  }
  {
    interval_minutes: interval,
    training_rows: history.length(),
    observed_rows: readings.length(),
    missing_intervals,
    evaluated_rows,
    normal_rows,
    abnormal_rows,
    insufficient_baseline_rows,
    findings,
  }
}
