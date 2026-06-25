# Graduate Statistics Portfolio

Curated public portfolio of graduate statistics work in R. The repo features
two applied modeling projects selected from a private coursework archive and
rewritten as public-safe, reviewer-facing artifacts.

## Featured Projects

| Project | What it demonstrates | Primary artifacts |
| --- | --- | --- |
| [Nonlinear Signal Modeling and Extrapolation](projects/nonlinear-signal-modeling/README.md) | Model family search, basis expansion, polynomial paths, Fourier regression, frequency tuning, residual diagnostics, and extrapolation checks | R script, synthetic public data, model-search tables, figures |
| [Clinical Risk Modeling with GLMs](projects/clinical-risk-glm/README.md) | Staged logistic GLMs, repeated stratified cross-validation, log-loss selection, Brier score, AUC, calibration, thresholds, and sensitivity modeling | Sanitized public data, R script, model-comparison tables, figures |

## Quick Start

Run the full public pipeline from the repo root:

```bash
make all
```

That command regenerates public data where appropriate, runs both analyses,
creates figures and Markdown summaries, and checks the public-safety boundary.

Run scripts individually:

```bash
Rscript --vanilla R/generate_public_data.R
Rscript --vanilla R/nonlinear_signal_modeling.R
Rscript --vanilla R/clinical_risk_glm.R
Rscript --vanilla R/validate_public_safety.R
```

## Skills Demonstrated

- Nonlinear model family search
- Grid search and parameter sweeps
- Polynomial basis expansion and incremental R-squared review
- Harmonic and Fourier-series regression
- Frequency tuning and extrapolation plausibility checks
- Residual diagnostics and nonparametric smoothing benchmarks
- Staged GLM comparison
- Repeated stratified k-fold cross-validation
- Log-loss model selection with Brier score, AUC, AIC, and BIC review
- Spline and interaction checks
- Classification-tree benchmark tuning
- Calibration and threshold analysis
- Sensitivity modeling for interpretation

See [docs/skills-index.md](docs/skills-index.md) for the project-by-skill map.

## Public-Safety Boundary

This repo is a curated public derivative, not a mirror of the private
coursework workspace. It excludes course prompts, syllabi, lecture notes,
transcripts, private paths, raw assignment packets, source documents, direct
record IDs, raw clinical text fields, and auth material.

See [docs/public-safety.md](docs/public-safety.md).
