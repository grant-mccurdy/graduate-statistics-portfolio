# Clinical Risk Modeling with GLMs

This project models a binary clinical risk outcome with staged logistic
regression, cross-validation, calibration review, threshold analysis, and a
tree-based benchmark.

## Methods Demonstrated

- Candidate sequence of interpretable GLMs
- Nested and staged model building
- Repeated stratified 5-fold cross-validation
- Primary model selection by CV log loss
- Brier score, AUC, AIC, and BIC as secondary checks
- Spline terms and interaction tests
- Tuned classification tree as a flexible benchmark
- Calibration analysis and threshold operating characteristics
- Fuller sensitivity model retained for interpretation

## Public Artifacts

- Data: `data/public/clinical_risk_public.csv`
- Source: `R/clinical_risk_glm.R`
- Summary: `reports/clinical_summary.md`
- Model comparison: `reports/clinical_model_comparison.csv`
- Tree tuning: `reports/clinical_tree_tuning.csv`
- Calibration: `reports/clinical_calibration.csv`
- Thresholds: `reports/clinical_thresholds.csv`
- Figures: `figures/clinical_model_comparison.png`,
  `figures/clinical_calibration.png`,
  `figures/clinical_thresholds.png`

