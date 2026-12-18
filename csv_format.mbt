///|
/// Export a minimal evidence table for spreadsheets. Values are diagnostic,
/// not direct evidence of a fault. String fields are fixed codes without commas.
pub fn findings_csv(report : Report) -> String {
  let lines = ["line,epoch_minute,code,observed_kw,baseline_kw,threshold_kw"]
  for f in report.findings {
    let timestamp = match f.minute {
      Some(x) => x.to_string()
      None => ""
    }
    let observed = match f.observed_kw {
      Some(x) => x.to_string()
      None => ""
    }
    let baseline = match f.baseline_kw {
      Some(x) => x.to_string()
      None => ""
    }
    let threshold = match f.threshold_kw {
      Some(x) => x.to_string()
      None => ""
    }
    lines.push(
      "\{f.line},\{timestamp},\{f.code},\{observed},\{baseline},\{threshold}",
    )
  }
  lines.join("\n") + "\n"
}
