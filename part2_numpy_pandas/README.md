# FoodSafety Insights — Part 2: NumPy & Pandas

Synthetic restaurant inspection data (2022–2025), supplied with the course; four raw CSVs in `data/` copied from the Part 1 archive. No external data calls.

## Run
From this folder: `pip install -r requirements.txt`, then `jupyter notebook foodsafety_part2.ipynb`. Run all cells in order. Random seed 42.

## Quality and cleaning
The notebook prints a measured quality log (21 checks), removal counts, missing counts and percentages, and key/merge assertions. ZIPs are normalized, dates parsed with mixed formats, borough aliases mapped with ZIP-prefix fallback, cuisine labels mapped with aliases and approximate matching (unmatched labels Unknown). Invalid outlet counts become missing and size Unknown. Missing ZIP and permit dates are retained; no invented exact values. Duplicate inspection IDs and duplicate establishment/date/type visits keep the first row. Invalid dates, orphan inspections, orphan citations and unknown citation codes are removed. Master code critical flags take precedence. Invalid scores are replaced with surviving citation points; valid disagreements are flagged and retained. No surviving citations implies zero for a repaired score, a limitation. Missing grades are inferred and flagged: pre-permit N, initial scores 14+ Z, otherwise score band. Existing pending grades remain pending.

## Features and analysis
Previous visit dates use all visits; previous score and earlier poor counts use initial cycle visits only. Repeat offender means at least two initial scores of 28 or higher; historical visit flags exclude the current visit. First-visit history stays missing. Size: independent 1, small group 2–5, chain 6+. Score bands A 0–13, B 14–27, C 28+. Percentile ties may exceed 10%. Monthly means pool years; quarterly and borough baseline means weight months equally. Small groups (<30 visits) are flagged. Observational comparisons are not causal; fuzzy cuisine mapping may misclassify labels.

## AI assistance
ChatGPT assisted with code, notebook review, portability corrections, documentation and execution testing. The student should review the code and interpretations and be able to explain them before submission.
## Validation checklist

- Check that all four CSV files are available in the data folder.
- Run all notebook cells in order.
- Confirm that all aggregation checks pass.
- Review missing values, merge integrity and small sample sizes before interpreting results.
