# FoodSafety Insights - Part 1

## Project Overview
Restaurant Inspection Intelligence using Python.

## Dataset
Synthetic restaurant inspection data from Riverton.

## Data Files
- establishments.csv
- inspections.csv
- violations.csv
- violation_codes.csv

## Cleaning Rules
- Standardized borough and cuisine names.
- Validated ZIP codes and dates.
- Removed duplicate and orphan records.
- Repaired invalid scores using violation points.
- Retained plausible scores despite disagreements.
- Normalized pending grades to Z.

## Grade Thresholds
- A: 0-13
- B: 14-27
- C: 28 and above

## Results
- Valid inspections: 31739
- Valid violations: 101452
- High risk inspections: 2292
- Closed without recorded reopening: 39

## How to Run
1. Install dependencies using pip install -r requirements.txt
2. Open foodsafety_part1.ipynb.
3. Run all cells from top to bottom.

## AI Disclosure
ChatGPT assisted with coding and explanations.

## Review notes
Run from this folder with the supplied data directory. Watch means an A-band score with at least two critical violations (analytical threshold). ZIP prefixes are inferred from observed data. Invalid violation codes can understate recomputed totals; no retained violations implies zero for score repair. Closure/reopening sets do not establish chronological order. AI also assisted with notebook review and corrections.
## Validation and Limitations

- Original inspections: 32,439
- Valid inspections: 31,739
- Removed inspections: 700
- Original violations: 102,404
- Valid violations: 101,452
- Risk classification totals were verified.
- Reopening counts indicate recorded events,
  not necessarily their chronological order.
