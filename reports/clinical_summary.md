# Clinical Risk Modeling with GLMs

The analysis compares a staged sequence of interpretable logistic regression models, selects the prediction model by repeated-CV log loss, and uses calibration and threshold checks to evaluate probability-scale behavior.

## Selected Model

- Selected GLM: Core clinical
- Repeated-CV log loss: 0.363
- Repeated-CV Brier score: 0.116
- Repeated-CV AUC: 0.775
- Best tree benchmark log loss: 0.415

## Candidate GLM Comparison

| Model | Parameters | LogLoss | Brier | AUC | AIC | BIC | Delta_LogLoss |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Core clinical |  4 | 0.363 | 0.116 | 0.775 | 131.117 | 147.054 | 0.000 |
| Focused comorbidity clinical |  6 | 0.370 | 0.117 | 0.766 | 130.350 | 152.661 | 0.007 |
| Comorbidity clinical |  8 | 0.390 | 0.123 | 0.754 | 132.362 | 161.048 | 0.027 |
| Full clinical | 10 | 0.406 | 0.128 | 0.752 | 133.563 | 168.624 | 0.043 |
| Mean-only baseline |  0 | 0.415 | 0.124 | 0.483 | 150.349 | 153.536 | 0.051 |
| BMI only: linear |  1 | 0.416 | 0.125 | 0.554 | 149.776 | 156.150 | 0.052 |
| Full clinical + BMI x age | 11 | 0.417 | 0.131 | 0.744 | 135.511 | 173.760 | 0.054 |
| Full clinical + BMI x tobacco | 11 | 0.418 | 0.132 | 0.748 | 135.072 | 173.321 | 0.055 |
| Demographics + BMI |  4 | 0.419 | 0.125 | 0.611 | 149.184 | 165.121 | 0.056 |
| Full clinical + BMI spline | 12 | 0.420 | 0.132 | 0.743 | 135.831 | 177.267 | 0.057 |
| Full clinical + BMI x albumin | 11 | 0.424 | 0.132 | 0.747 | 135.467 | 173.716 | 0.061 |
| BMI only: spline |  3 | 0.425 | 0.128 | 0.525 | 152.813 | 165.562 | 0.061 |

## Top Tree Benchmark Settings

| cp | minbucket | maxdepth | LogLoss | Brier | AUC |
| --- | --- | --- | --- | --- | --- |
| 0.001 | 20 | 2 | 0.415 | 0.124 | 0.483 |
| 0.001 | 20 | 3 | 0.415 | 0.124 | 0.483 |
| 0.001 | 20 | 4 | 0.415 | 0.124 | 0.483 |
| 0.005 | 20 | 2 | 0.415 | 0.124 | 0.483 |
| 0.005 | 20 | 3 | 0.415 | 0.124 | 0.483 |
| 0.005 | 20 | 4 | 0.415 | 0.124 | 0.483 |

## Calibration

| Risk_group | N | Expected_events | Observed_events | Mean_predicted | Observed_rate |
| --- | --- | --- | --- | --- | --- |
| [0.0028,0.038] | 36 |  0.7 |  0 | 1.9% | 0.0% |
| (0.038,0.0684] | 36 |  1.9 |  2 | 5.2% | 5.6% |
| (0.0684,0.116] | 35 |  3.1 |  2 | 8.8% | 5.7% |
| (0.116,0.273] | 36 |  6.2 |  9 | 17.2% | 25.0% |
| (0.273,0.614] | 36 | 14.2 | 13 | 39.4% | 36.1% |

## Threshold Operating Characteristics

| Threshold | Flagged | Flagged_rate | Sensitivity | Specificity | PPV | NPV |
| --- | --- | --- | --- | --- | --- | --- |
| 5% | 127 | 70.9% | 100.0% | 34.0% | 20.5% | 100.0% |
| 10% |  79 | 44.1% | 88.5% | 63.4% | 29.1% | 97.0% |
| 15% |  54 | 30.2% | 65.4% | 75.8% | 31.5% | 92.8% |
| 20% |  47 | 26.3% | 61.5% | 79.7% | 34.0% | 92.4% |
| 30% |  27 | 15.1% | 38.5% | 88.9% | 37.0% | 89.5% |

## Public-Safe Interpretation

The selected GLM is used as the primary prediction model. The fuller clinical model is retained as a sensitivity lens for interpretation even when it is not selected by the primary prediction metric.
