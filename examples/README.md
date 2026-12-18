# Synthetic sample dataset

The data in this directory are deterministic simulated power readings, not real customer data. Training contains seven days (672 readings). Observations contain one later day with two deliberately omitted intervals, one blank reading, one high and one low load.

Run from repository root:

```sh
moon run cmd/main examples/training.csv examples/observations.csv
```

Expected: 93 evaluated readings, 91 normal and 2 abnormal. Two timestamp gaps and one missing reading are reported separately.
