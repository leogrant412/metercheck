///|
/// Read two local CSV files; all diagnostic logic is in the reusable library.
async fn main {
  let args = @env.args()
  if args.length() != 3 {
    println("Usage: metercheck TRAINING.csv OBSERVATIONS.csv (15-minute UTC grid)")
  } else {
    let training = @fs.read_text(args[1])
    let observations = @fs.read_text(args[2])
    let report = @lib.audit_csv(training, observations)
    println(@json.to_json(report).stringify(indent=2))
  }
}
