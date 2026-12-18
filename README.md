# MeterCheck · 智能电表数据审计

A dependency-free MoonBit library and offline CLI for auditable interval power diagnostics. It separates data-quality gaps from actual abnormal power values and explains each finding using a historical same-time baseline and robust MAD threshold.

## Quick start

Install the [MoonBit CLI](https://www.moonbitlang.com/download/) and run from the repository root:

```sh
moon check
moon test --target native
moon run cmd/main examples/training.csv examples/observations.csv
```

The synthetic demonstration uses 672 prior training readings. Expected: 93 evaluated observations, 91 normal and 2 abnormal; two missing intervals and one blank measurement are reported separately. Run `python examples/verify_demo.py` to verify the included JSON report.

- [Full API and documentation](README.mbt.md)
- [中文设计及验收说明](DESIGN.zh.md)
- [Synthetic input and output files](examples/)

**Scope:** single-meter imported active power; fixed UTC time grid; offline data analysis only. The output flags are not proof of equipment damage or communication faults. The sample data are synthetic.

**AI collaboration:** the initial implementation was prepared with OpenAI AI assistance. The human entrant must review, understand and validate the work before submission.

Licensed under Apache-2.0.
