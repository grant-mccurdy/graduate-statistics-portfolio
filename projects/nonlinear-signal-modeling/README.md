# Nonlinear Signal Modeling and Extrapolation

This project models a nonlinear oscillatory signal and estimates expected
response values both inside and beyond the observed range.

## Methods Demonstrated

- Kernel smoothing benchmark before choosing a parametric model
- Polynomial regression path from degrees 1 through 30
- Incremental R-squared and elbow review
- Adjusted R-squared, AIC, and BIC model comparison
- Sinusoidal regression with frequency tuning
- Fourier-series regression with grid search over frequency and harmonics
- Residual diagnostics and extrapolation plausibility checks

## Public Artifacts

- Data: `data/public/nonlinear_signal_public.csv`
- Source: `R/nonlinear_signal_modeling.R`
- Summary: `reports/nonlinear_summary.md`
- Model search: `reports/nonlinear_model_search.csv`
- Fourier grid: `reports/nonlinear_fourier_grid.csv`
- Figures: `figures/nonlinear_shape.png`,
  `figures/nonlinear_polynomial_path.png`,
  `figures/nonlinear_fourier_fit.png`,
  `figures/nonlinear_diagnostics.png`

