# MeterCheck | 智能电表数据审计

MeterCheck is an offline, dependency-free MoonBit library and command-line application for inspecting interval power readings from a single electricity meter. It separates data-quality problems from abnormal load rather than substituting missing data with zero. No API keys, cloud accounts or real meter records are required.

## 快速开始

1. 安装 [MoonBit 命令行工具](https://www.moonbitlang.com/download/)。
2. 在仓库根目录执行：

```sh
moon check
moon test --target native
moon run cmd/main examples/training.csv examples/observations.csv
```

The command prints a JSON diagnostic report. Redirect stdout to save it:

```sh
moon run cmd/main examples/training.csv examples/observations.csv > report.json
```

## 数据格式

Each file is strict two-column CSV (UTF-8, no quoted fields), with header `epoch_minute,kw`. The first column is an integer minute index from the Unix UTC epoch, aligned to the 15-minute grid for the default configuration. The second is average **imported active power in kW**, not cumulative energy. Empty power means missing; zero is a valid measurement. Negative/export power and non-finite values are deliberately unsupported. Input rows should be in chronological order. The baseline and observation files must be time-disjoint, with all training timestamps earlier than observations.

The example files are deterministic **synthetic** measurements, not actual electricity usage. They cover 7 training days and an observation day with two missing intervals, one blank power measurement, one high and one low load.

## 核心算法

For each daily time slot, compute the median of valid prior training readings, and the median absolute deviation (MAD). Require at least three historical points by default. The threshold is the largest of:

- 0.5 kW absolute floor;
- 35% of baseline load;
- 3 × 1.4826 × MAD.

A reading whose absolute deviation exceeds the threshold is flagged high or low. The report retains the observed value, historical baseline and threshold, making each load finding explainable. Missing timestamps between accepted readings are counted without interpolation. Duplicate and out-of-order observations are ignored for scoring; unavailable or invalid power is recorded separately. Missing intervals outside the supplied observation bounds cannot be inferred. A missing timestamp may represent communication dropout, but no fault cause is proven.

The reusable library offers `audit_csv(training, observations, interval=15, minimum_history=3, floor_kw=0.5, relative=0.35)`. Interval length must divide 1440 minutes. Training records must be valid and sorted. A training day need not be complete; insufficient history is reported explicitly. The CLI uses the defaults.

## 验证与限制

- Tests check normal, high and low load, missing samples, zero-load, malformed data, duplicate and out-of-order input, insufficient history, time leakage and invalid parameters.
- Results are evidence-based flags, not claims of electricity theft, hardware damage or a substitute for an electrical safety assessment.
- Single-meter imported power only; no live meter control, no automatic switching; no user credentials.
- Time slots use a fixed UTC grid and do not model days of the week, holidays or daylight-saving changes. New operating patterns may generate false alarms. For field deployment, validate on real labeled data and tune thresholds.
- The library scores each observation against the earlier fixed reference only; it does not learn from the evaluation period.

## 参赛开发说明

This project is prepared with AI coding assistance. The human entrant must review the design, run the tests, understand the diagnostic decisions, and take responsibility for the submitted work. See `DESIGN.zh.md` for the Chinese walkthrough.

Apache-2.0 license.
