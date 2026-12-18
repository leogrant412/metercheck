///|
fn training() -> String {
  "epoch_minute,kw\n0,2.0\n15,4.0\n30,1.0\n1440,2.1\n1455,4.2\n1470,1.0\n2880,1.9\n2895,3.8\n2910,1.0\n"
}

///|
test "normal load, high load and low load are distinguishable" {
  let report = @metercheck.audit_csv(
    training(),
    "epoch_minute,kw\n4320,2.1\n4335,9.0\n4350,0.0\n",
  )
  assert_eq(report.evaluated_rows, 3)
  assert_eq(report.normal_rows, 1)
  assert_eq(report.abnormal_rows, 2)
  assert_eq(report.findings[0].code, "high_load")
  assert_eq(report.findings[1].code, "low_load")
  assert_eq(report.findings[0].baseline_kw, Some(4.0))
}

///|
test "absent samples are not silently interpreted as zero power" {
  let report = @metercheck.audit_csv(
    training(),
    "epoch_minute,kw\n4320,\n4350,1.0\n",
  )
  assert_eq(report.missing_intervals, 1L)
  assert_eq(report.evaluated_rows, 1)
  assert_eq(report.abnormal_rows, 0)
  assert_eq(report.findings[0].code, "missing_power")
  assert_eq(report.findings[1].code, "missing_intervals")
}

///|
test "zero power is a valid measurement" {
  let report = @metercheck.audit_csv(training(), "epoch_minute,kw\n4320,0\n")
  assert_eq(report.evaluated_rows, 1)
  assert_eq(report.findings[0].code, "low_load")
}

///|
test "duplicate and out-of-order rows are not scored twice" {
  let report = @metercheck.audit_csv(
    training(),
    "epoch_minute,kw\n4320,2\n4335,4\n4335,99\n4320,99\n4350,1\n",
  )
  assert_eq(report.evaluated_rows, 3)
  assert_eq(report.abnormal_rows, 0)
  assert_eq(report.findings[0].code, "duplicate_timestamp")
  assert_eq(report.findings[1].code, "out_of_order")
}

///|
test "unknown slots report insufficient baseline" {
  let report = @metercheck.audit_csv(training(), "epoch_minute,kw\n4365,8\n")
  assert_eq(report.evaluated_rows, 0)
  assert_eq(report.insufficient_baseline_rows, 1)
  assert_eq(report.findings[0].code, "insufficient_baseline")
}

///|
test "invalid numeric measurements cannot contaminate scores" {
  let report = @metercheck.audit_csv(
    training(),
    "epoch_minute,kw\n4320,-1\n4335,abc\n4350,NaN\n",
  )
  assert_eq(report.evaluated_rows, 0)
  assert_eq(report.findings.length(), 3)
  assert_eq(report.findings[0].code, "invalid_power")
}

///|
test "invalid or misaligned timestamps are reported" {
  let report = @metercheck.audit_csv(
    training(),
    "epoch_minute,kw\nwrong,2\n4321,2\n4320,2\n",
  )
  assert_eq(report.evaluated_rows, 1)
  assert_eq(report.findings.length(), 2)
  assert_eq(report.findings[0].code, "invalid_timestamp")
  assert_eq(report.findings[1].code, "misaligned_timestamp")
}

///|
test "overlapping training rejected" {
  let succeeded = try {
    ignore(@metercheck.audit_csv(training(), "epoch_minute,kw\n2880,2\n"))
    true
  } catch {
    _ => false
  }
  assert_false(succeeded)
}

///|
test "bad training rejected" {
  let succeeded = try {
    ignore(
      @metercheck.audit_csv(
        "epoch_minute,kw\n0,\n", "epoch_minute,kw\n4320,2\n",
      ),
    )
    true
  } catch {
    _ => false
  }
  assert_false(succeeded)
}

///|
test "invalid configuration rejected" {
  let succeeded = try {
    ignore(
      @metercheck.audit_csv(training(), "epoch_minute,kw\n4320,2\n", interval=7),
    )
    true
  } catch {
    _ => false
  }
  assert_false(succeeded)
}

///|
test "CRLF accepted" {
  let report = @metercheck.audit_csv(
    training(),
    "epoch_minute,kw\r\n4320,2\r\n",
  )
  assert_eq(report.normal_rows, 1)
}
