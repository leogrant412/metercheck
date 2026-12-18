///|
test "quality summary separates missing values from abnormal load" {
  let report = @metercheck.audit_csv(
    "epoch_minute,kw\n0,2\n15,2\n30,2\n1440,2\n1455,2\n1470,2\n2880,2\n2895,2\n2910,2\n",
    "epoch_minute,kw\n4320,\n4350,10\n",
  )
  let summary = @metercheck.summarize_quality(report)
  assert_eq(summary.missing_power_rows, 1)
  assert_eq(summary.missing_intervals, 1L)
  assert_eq(summary.abnormal_rows, 1)
  assert_eq(summary.invalid_power_rows, 0)
}
