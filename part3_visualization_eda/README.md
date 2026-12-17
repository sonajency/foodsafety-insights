# Part 3 — Visualization, EDA and Business Thinking

## Run locally
Install dependencies with `pip install -r requirements.txt`, then open `foodsafety_part3.ipynb` in Jupyter and run all cells from the part folder. The four supplied synthetic CSVs are committed in `data/`; no external services are needed. Charts are regenerated in `charts/`.

## Methods and limitations
Initial cycle visits are the main analysis population. Invalid scores are repaired using violation points; plausible disagreements are retained. Extreme valid scores are retained. June–September is the summer definition. Groups below 30 visits are masked; borough-centering and shrinkage are descriptive adjustments, not causal controls. Follow-up matching uses the first re-inspection within 60 days; overlapping initial windows can share a follow-up. Confidence limits are approximate and do not account for repeated establishments. The temporal back-test uses 2022–2024 training and the first 2025 initial visit per establishment, with seed 42 for random selection and ties. Historical risk C-band lift is 1.96; random comparison lift is 0.85. A single synthetic holdout is not sufficient for operational deployment.

## Validation and AI assistance
The revised notebook was executed from a fresh local Python kernel with the supplied CSVs without errors. ChatGPT assisted with code, interpretations, debugging and packaging; the submitter should review and be able to explain all methods and results. Git branch and merge are performed separately by the submitter.
## Analysis Navigation

- [Analysis notebook](foodsafety_part3.ipynb)
- [Generated charts](charts/)
- [Source datasets](data/)
- [Python dependencies](requirements.txt)

Refer to the notebook for chart interpretations, correlation analysis, inspection funnel, fairness analysis, back-testing and business briefing.

Results are based on synthetic data and should not be treated as real restaurant safety ratings.
