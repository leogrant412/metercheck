///|
/// Read two local CSV files; select an output format for different workflows.
async fn main {
  let args = @env.args()
  if args.length() == 2 && args[1] == "--help" {
    println(
      "Usage: metercheck TRAINING.csv OBSERVATIONS.csv [--summary|--ranked|--csv]",
    )
    return
  }
  if args.length() < 3 || args.length() > 4 {
    fail(
      "Usage: metercheck TRAINING.csv OBSERVATIONS.csv [--summary|--ranked|--csv]",
    )
  }
  let training = @fs.read_text(args[1])
  let observations = @fs.read_text(args[2])
  let report = @lib.audit_csv(training, observations)
  let format = if args.length() == 4 { args[3] } else { "--json" }
  match format {
    "--json" => println(@json.to_json(report).stringify(indent=2))
    "--summary" =>
      println(@json.to_json(@lib.summarize_quality(report)).stringify(indent=2))
    "--ranked" =>
      println(@json.to_json(@lib.rank_anomalies(report)).stringify(indent=2))
    "--csv" => println(@lib.findings_csv(report).trim_end().to_owned())
    _ => fail("Unknown output format; use --summary, --ranked or --csv")
  }
}
