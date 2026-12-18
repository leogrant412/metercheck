"""Assert the end-to-end output matches known synthetic injections."""
import json
import sys

with open(sys.argv[1] if len(sys.argv) > 1 else "examples/report.json") as f:
    r = json.load(f)

assert r["training_rows"] == 672 and r["observed_rows"] == 94
assert int(r["missing_intervals"]) == 2
assert r["evaluated_rows"] == 93 and r["normal_rows"] == 91
assert r["abnormal_rows"] == 2 and r["insufficient_baseline_rows"] == 0
assert sorted((x["code"], int(x["minute"])) for x in r["findings"]) == sorted([
    ("missing_power", 10830),
    ("missing_intervals", 10485),
    ("high_load", 10560),
    ("low_load", 11205),
])
print("End-to-end synthetic expected findings: PASS")
