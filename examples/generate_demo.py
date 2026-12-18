"""Produce deterministic, fully synthetic meter data for the example."""
from pathlib import Path
import csv
import math

OUT = Path(__file__).resolve().parents[1] / "examples"

def load(slot):
    h = slot / 4
    return 0.8 + (3.2 if 7 <= h < 10 else 0) + (2.3 if 17 <= h < 22 else 0) + 0.35 * math.sin(h * math.pi / 12)

with (OUT / "training.csv").open("w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["epoch_minute", "kw"])
    for d in range(7):
        for s in range(96):
            w.writerow([d * 1440 + s * 15, f"{load(s) + 0.08 * math.sin(d * 2 + s):.3f}"])
with (OUT / "observations.csv").open("w", newline="") as f:
    w = csv.writer(f)
    w.writerow(["epoch_minute", "kw"])
    for s in range(96):
        if s in (25, 26):
            continue
        v = load(s) + 0.06 * math.sin(s)
        if s == 32:
            v += 5
        if s == 75:
            v = 0.1
        w.writerow([7 * 1440 + s * 15, "" if s == 50 else f"{v:.3f}"])
