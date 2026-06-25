# Nonlinear Signal Modeling and Extrapolation

The analysis compares nonparametric smoothing, polynomial regression, sinusoidal regression, and Fourier-series regression for a nonlinear oscillatory signal.

## Key Results

| Metric | Value |
| --- | --- |
| Rows | 260 |
| Observed distance range | 0.05 to 7.38 |
| Polynomial degree selected by BIC | 20 |
| Fourier harmonics selected by BIC | 3 |
| Fourier frequency selected by BIC | 2.1 |
| Fourier adjusted R-squared | 0.911 |
| Fourier RMSE | 0.765 |
| Estimated mean response at distance 10 | 16.57 (95% CI 15.892 to 17.249) |

## Kernel Estimates

| distance | fit | lower_95 | upper_95 |
| --- | --- | --- | --- |
| 0.1 | 8.691 | 8.6 | 8.893 |
| 1 | 8.653 | 8.456 | 8.862 |

## Public-Safe Interpretation

The selected Fourier-series model provides the strongest complexity-penalized parametric description among the searched candidates. The extrapolated estimate at distance 10 is still treated cautiously because it is outside the observed range.
