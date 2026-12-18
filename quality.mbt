///|
/// Summarize issues independently of load abnormalities for downstream tools.
#derive(Debug, ToJson)
pub struct QualitySummary {
  invalid_timestamp_rows : Int32
  malformed_rows : Int32
  duplicate_rows : Int32
  out_of_order_rows : Int32
  missing_power_rows : Int32
  invalid_power_rows : Int32
  missing_intervals : Int64
  normal_rows : Int32
  abnormal_rows : Int32
  insufficient_baseline_rows : Int32
}

///|
/// Data-quality counts retain the distinction between lost intervals and missing values.
pub fn summarize_quality(report : Report) -> QualitySummary {
  let mut invalid_timestamp_rows = 0
  let mut malformed_rows = 0
  let mut duplicate_rows = 0
  let mut out_of_order_rows = 0
  let mut missing_power_rows = 0
  let mut invalid_power_rows = 0
  for f in report.findings {
    match f.code {
      "invalid_timestamp" | "misaligned_timestamp" =>
        invalid_timestamp_rows += 1
      "malformed_row" => malformed_rows += 1
      "duplicate_timestamp" => duplicate_rows += 1
      "out_of_order" => out_of_order_rows += 1
      "missing_power" => missing_power_rows += 1
      "invalid_power" => invalid_power_rows += 1
      _ => ()
    }
  }
  {
    invalid_timestamp_rows,
    malformed_rows,
    duplicate_rows,
    out_of_order_rows,
    missing_power_rows,
    invalid_power_rows,
    missing_intervals: report.missing_intervals,
    normal_rows: report.normal_rows,
    abnormal_rows: report.abnormal_rows,
    insufficient_baseline_rows: report.insufficient_baseline_rows,
  }
}
