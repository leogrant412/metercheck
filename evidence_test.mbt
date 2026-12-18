///|
test "rank_anomalies prioritizes threshold-normalized severity" {
  let report = @metercheck.audit_csv(
    "epoch_minute,kw\n0,2\n15,4\n1440,2\n1455,4\n2880,2\n2895,4\n", "epoch_minute,kw\n4320,3\n4335,12\n",
  )
  let ranked = @metercheck.rank_anomalies(report)
  assert_eq(ranked.length(), 2)
  assert_eq(ranked[0].minute, 4335L)
  assert_eq(ranked[0].direction, "high_load")
  assert_eq(ranked[0].deviation_kw, 8.0)
  assert_true(ranked[0].severity_ratio > ranked[1].severity_ratio)
}
