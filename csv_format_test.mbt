///|
test "CSV output preserves unavailable values as empty fields" {
  let report = @metercheck.audit_csv(
    "epoch_minute,kw\n0,2\n1440,2\n2880,2\n", "epoch_minute,kw\n4320,\n",
  )
  assert_eq(
    @metercheck.findings_csv(report),
    "line,epoch_minute,code,observed_kw,baseline_kw,threshold_kw\n2,4320,missing_power,,,\n",
  )
}
