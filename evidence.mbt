///|
#derive(Debug, ToJson)
pub struct LoadEvidence {
  minute : Int64
  direction : String
  observed_kw : Double
  baseline_kw : Double
  threshold_kw : Double
  deviation_kw : Double
  severity_ratio : Double
}

///|
/// Rank load anomalies by deviation relative to their own thresholds.
/// A score above 1 means a value exceeded the configured limit.
pub fn rank_anomalies(report : Report) -> Array[LoadEvidence] {
  let entries : Array[LoadEvidence] = []
  for f in report.findings {
    match (f.minute, f.observed_kw, f.baseline_kw, f.threshold_kw) {
      (Some(m), Some(v), Some(b), Some(t)) if t > 0.0 &&
        (f.code == "high_load" || f.code == "low_load") => {
        let deviation = v - b
        entries.push({
          minute: m,
          direction: f.code,
          observed_kw: v,
          baseline_kw: b,
          threshold_kw: t,
          deviation_kw: deviation,
          severity_ratio: deviation.abs() / t,
        })
      }
      _ => ()
    }
  }
  entries.sort_by(fn(a, b) {
    if a.severity_ratio > b.severity_ratio {
      -1
    } else if a.severity_ratio < b.severity_ratio {
      1
    } else if a.minute < b.minute {
      -1
    } else if a.minute > b.minute {
      1
    } else {
      0
    }
  })
  entries
}
