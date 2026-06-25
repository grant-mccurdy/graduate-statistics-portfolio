ensure_dir <- function(path) {
  if (!dir.exists(path)) {
    dir.create(path, recursive = TRUE, showWarnings = FALSE)
  }
}

format_num <- function(x, digits = 3) {
  formatC(x, format = "f", digits = digits)
}

format_percent <- function(x, digits = 1) {
  paste0(formatC(100 * x, format = "f", digits = digits), "%")
}

log_loss <- function(y, p) {
  p <- pmin(pmax(p, 1e-6), 1 - 1e-6)
  -mean(y * log(p) + (1 - y) * log(1 - p))
}

brier_score <- function(y, p) {
  mean((y - p)^2)
}

auc_simple <- function(y, p) {
  pos <- p[y == 1]
  neg <- p[y == 0]
  if (length(pos) == 0 || length(neg) == 0) {
    return(NA_real_)
  }
  mean(outer(pos, neg, ">")) + 0.5 * mean(outer(pos, neg, "=="))
}

make_stratified_folds <- function(y, k = 5) {
  folds <- integer(length(y))
  for (value in sort(unique(y))) {
    idx <- sample(which(y == value))
    folds[idx] <- rep(seq_len(k), length.out = length(idx))
  }
  folds
}

predict_tree_prob <- function(model, new_data) {
  pred <- predict(model, newdata = new_data, type = "prob")
  if ("Leak" %in% colnames(pred)) {
    pred[, "Leak"]
  } else {
    rep(0, nrow(new_data))
  }
}

write_markdown_table <- function(data) {
  header <- paste(names(data), collapse = " | ")
  divider <- paste(rep("---", ncol(data)), collapse = " | ")
  rows <- apply(data, 1, function(row) paste(row, collapse = " | "))
  paste(c(paste0("| ", header, " |"), paste0("| ", divider, " |"), paste0("| ", rows, " |")), collapse = "\n")
}

ensure_dir("figures")
ensure_dir("reports")

if (!requireNamespace("splines", quietly = TRUE)) {
  stop("Package 'splines' is required.", call. = FALSE)
}
if (!requireNamespace("rpart", quietly = TRUE)) {
  stop("Package 'rpart' is required. Install it before running this analysis.", call. = FALSE)
}

clinical <- read.csv("data/public/clinical_risk_public.csv")
clinical$leak <- as.integer(clinical$leak)
clinical$gender <- factor(clinical$gender)
clinical$race <- factor(clinical$race)
clinical$tobacco <- as.integer(clinical$tobacco)
clinical$diabetes <- as.integer(clinical$diabetes)
clinical$cad_pad <- as.integer(clinical$cad_pad)
clinical$cancer <- as.integer(clinical$cancer)
clinical$op_len_hours <- clinical$op_len_minutes / 60
clinical$leak_factor <- factor(clinical$leak, levels = c(0, 1), labels = c("No leak", "Leak"))

candidate_formulas <- list(
  "Mean-only baseline" = leak ~ 1,
  "BMI only: linear" = leak ~ bmi,
  "BMI only: spline" = leak ~ splines::ns(bmi, df = 3),
  "Demographics + BMI" = leak ~ bmi + age + gender + race,
  "Core clinical" = leak ~ bmi + age + albumin_g_dl + op_len_hours,
  "Focused comorbidity clinical" = leak ~ bmi + age + tobacco + cancer + albumin_g_dl + op_len_hours,
  "Comorbidity clinical" = leak ~ bmi + age + tobacco + diabetes + cad_pad + cancer + albumin_g_dl + op_len_hours,
  "Full clinical" = leak ~ bmi + age + gender + race + tobacco + diabetes + cad_pad + cancer + albumin_g_dl + op_len_hours,
  "Full clinical + BMI spline" = leak ~ splines::ns(bmi, df = 3) + age + gender + race + tobacco + diabetes + cad_pad + cancer + albumin_g_dl + op_len_hours,
  "Full clinical + BMI x albumin" = leak ~ bmi * albumin_g_dl + age + gender + race + tobacco + diabetes + cad_pad + cancer + op_len_hours,
  "Full clinical + BMI x age" = leak ~ bmi * age + gender + race + tobacco + diabetes + cad_pad + cancer + albumin_g_dl + op_len_hours,
  "Full clinical + BMI x tobacco" = leak ~ bmi * tobacco + age + gender + race + diabetes + cad_pad + cancer + albumin_g_dl + op_len_hours
)

cv_repeats <- 10
cv_folds <- 5
set.seed(53610)
cv_rows <- data.frame()

for (repeat_id in seq_len(cv_repeats)) {
  set.seed(53610 + repeat_id)
  folds <- make_stratified_folds(clinical$leak, k = cv_folds)
  for (model_name in names(candidate_formulas)) {
    predictions <- rep(NA_real_, nrow(clinical))
    for (fold_id in seq_len(cv_folds)) {
      train_data <- clinical[folds != fold_id, ]
      test_data <- clinical[folds == fold_id, ]
      fit <- suppressWarnings(glm(candidate_formulas[[model_name]], data = train_data, family = binomial()))
      predictions[folds == fold_id] <- predict(fit, newdata = test_data, type = "response")
    }
    cv_rows <- rbind(
      cv_rows,
      data.frame(
        Model = model_name,
        Repeat = repeat_id,
        LogLoss = log_loss(clinical$leak, predictions),
        Brier = brier_score(clinical$leak, predictions),
        AUC = auc_simple(clinical$leak, predictions)
      )
    )
  }
}

cv_mean <- aggregate(cbind(LogLoss, Brier, AUC) ~ Model, cv_rows, mean)
cv_sd <- aggregate(cbind(LogLoss, Brier, AUC) ~ Model, cv_rows, sd)
names(cv_sd)[2:4] <- paste0(names(cv_sd)[2:4], "_SD")

model_comparison <- merge(cv_mean, cv_sd, by = "Model")
model_comparison$Parameters <- vapply(
  model_comparison$Model,
  function(model_name) length(coef(suppressWarnings(glm(candidate_formulas[[model_name]], data = clinical, family = binomial())))) - 1,
  numeric(1)
)
model_comparison$AIC <- vapply(
  model_comparison$Model,
  function(model_name) AIC(suppressWarnings(glm(candidate_formulas[[model_name]], data = clinical, family = binomial()))),
  numeric(1)
)
model_comparison$BIC <- vapply(
  model_comparison$Model,
  function(model_name) BIC(suppressWarnings(glm(candidate_formulas[[model_name]], data = clinical, family = binomial()))),
  numeric(1)
)
model_comparison <- model_comparison[order(model_comparison$LogLoss), ]
model_comparison$Delta_LogLoss <- model_comparison$LogLoss - min(model_comparison$LogLoss)

selected_model_name <- model_comparison$Model[1]
selected_formula <- candidate_formulas[[selected_model_name]]
selected_model <- suppressWarnings(glm(selected_formula, data = clinical, family = binomial()))
selected_predictions <- predict(selected_model, newdata = clinical, type = "response")

tree_grid <- expand.grid(
  cp = c(0.001, 0.005, 0.01, 0.02),
  minbucket = c(5, 10, 20),
  maxdepth = c(2, 3, 4)
)
tree_rows <- data.frame()
tree_formula <- leak_factor ~ bmi + age + gender + race + tobacco + diabetes + cad_pad + cancer + albumin_g_dl + op_len_hours

for (repeat_id in seq_len(cv_repeats)) {
  set.seed(54610 + repeat_id)
  folds <- make_stratified_folds(clinical$leak, k = cv_folds)
  for (tree_id in seq_len(nrow(tree_grid))) {
    predictions <- rep(NA_real_, nrow(clinical))
    params <- tree_grid[tree_id, ]
    for (fold_id in seq_len(cv_folds)) {
      train_data <- clinical[folds != fold_id, ]
      test_data <- clinical[folds == fold_id, ]
      tree_fit <- rpart::rpart(
        tree_formula,
        data = train_data,
        method = "class",
        control = rpart::rpart.control(
          cp = params$cp,
          minbucket = params$minbucket,
          maxdepth = params$maxdepth
        )
      )
      predictions[folds == fold_id] <- predict_tree_prob(tree_fit, test_data)
    }
    tree_rows <- rbind(
      tree_rows,
      data.frame(
        cp = params$cp,
        minbucket = params$minbucket,
        maxdepth = params$maxdepth,
        Repeat = repeat_id,
        LogLoss = log_loss(clinical$leak, predictions),
        Brier = brier_score(clinical$leak, predictions),
        AUC = auc_simple(clinical$leak, predictions)
      )
    )
  }
}

tree_mean <- aggregate(cbind(LogLoss, Brier, AUC) ~ cp + minbucket + maxdepth, tree_rows, mean)
tree_sd <- aggregate(cbind(LogLoss, Brier, AUC) ~ cp + minbucket + maxdepth, tree_rows, sd)
names(tree_sd)[4:6] <- paste0(names(tree_sd)[4:6], "_SD")
tree_comparison <- merge(tree_mean, tree_sd, by = c("cp", "minbucket", "maxdepth"))
tree_comparison <- tree_comparison[order(tree_comparison$LogLoss), ]

calibration_groups <- cut(
  selected_predictions,
  breaks = unique(quantile(selected_predictions, probs = seq(0, 1, length.out = 6))),
  include.lowest = TRUE
)
calibration <- aggregate(
  cbind(predicted = selected_predictions, observed = clinical$leak),
  by = list(Risk_group = calibration_groups),
  mean
)
calibration_counts <- aggregate(
  clinical$leak,
  by = list(Risk_group = calibration_groups),
  function(z) c(n = length(z), events = sum(z))
)
calibration$N <- calibration_counts$x[, "n"]
calibration$Events <- calibration_counts$x[, "events"]
calibration$Expected_events <- calibration$predicted * calibration$N
calibration$Calibration_gap <- calibration$observed - calibration$predicted

threshold_values <- c(0.05, 0.10, 0.15, 0.20, 0.30)
threshold_rows <- lapply(threshold_values, function(threshold) {
  flagged <- selected_predictions >= threshold
  tp <- sum(flagged & clinical$leak == 1)
  fp <- sum(flagged & clinical$leak == 0)
  tn <- sum(!flagged & clinical$leak == 0)
  fn <- sum(!flagged & clinical$leak == 1)
  data.frame(
    Threshold = threshold,
    Flagged = sum(flagged),
    Flagged_rate = mean(flagged),
    Sensitivity = ifelse(tp + fn == 0, NA_real_, tp / (tp + fn)),
    Specificity = ifelse(tn + fp == 0, NA_real_, tn / (tn + fp)),
    PPV = ifelse(tp + fp == 0, NA_real_, tp / (tp + fp)),
    NPV = ifelse(tn + fn == 0, NA_real_, tn / (tn + fn))
  )
})
threshold_table <- do.call(rbind, threshold_rows)

write.csv(model_comparison, "reports/clinical_model_comparison.csv", row.names = FALSE)
write.csv(tree_comparison, "reports/clinical_tree_tuning.csv", row.names = FALSE)
write.csv(calibration, "reports/clinical_calibration.csv", row.names = FALSE)
write.csv(threshold_table, "reports/clinical_thresholds.csv", row.names = FALSE)

png("figures/clinical_model_comparison.png", width = 1300, height = 850, res = 150)
plot_data <- model_comparison[order(model_comparison$LogLoss, decreasing = TRUE), ]
par(mar = c(4.5, 11.5, 2.5, 1))
dotchart(
  plot_data$LogLoss,
  labels = plot_data$Model,
  pch = 19,
  color = ifelse(plot_data$Model == selected_model_name, "#A23E48", "#284B63"),
  xlab = "Repeated-CV log loss",
  main = "Candidate GLM Comparison"
)
abline(v = min(model_comparison$LogLoss), lty = 2, col = "#A23E48", lwd = 2)
par(mar = c(5.1, 4.1, 4.1, 2.1))
dev.off()

png("figures/clinical_calibration.png", width = 900, height = 800, res = 150)
plot(
  calibration$predicted,
  calibration$observed,
  pch = 19,
  col = "#284B63",
  xlim = c(0, max(calibration$predicted, calibration$observed) * 1.15),
  ylim = c(0, max(calibration$predicted, calibration$observed) * 1.15),
  xlab = "Mean predicted probability",
  ylab = "Observed event rate",
  main = "Calibration by Risk Group"
)
abline(0, 1, lty = 2, lwd = 2, col = "#A23E48")
text(calibration$predicted, calibration$observed, labels = seq_len(nrow(calibration)), pos = 3)
dev.off()

png("figures/clinical_thresholds.png", width = 1100, height = 750, res = 150)
plot(
  threshold_table$Threshold,
  threshold_table$Sensitivity,
  type = "b",
  pch = 19,
  ylim = c(0, 1),
  col = "#A23E48",
  xlab = "Risk threshold",
  ylab = "Metric",
  main = "Threshold Tradeoff"
)
lines(threshold_table$Threshold, threshold_table$Specificity, type = "b", pch = 19, col = "#284B63")
lines(threshold_table$Threshold, threshold_table$PPV, type = "b", pch = 19, col = "#2F6F4E")
legend("right", legend = c("Sensitivity", "Specificity", "PPV"), col = c("#A23E48", "#284B63", "#2F6F4E"), lwd = 2, pch = 19, bty = "n")
dev.off()

display_model <- model_comparison[, c("Model", "Parameters", "LogLoss", "Brier", "AUC", "AIC", "BIC", "Delta_LogLoss")]
display_model[, 3:8] <- round(display_model[, 3:8], 3)
display_tree <- head(tree_comparison[, c("cp", "minbucket", "maxdepth", "LogLoss", "Brier", "AUC")], 6)
display_tree[, 4:6] <- round(display_tree[, 4:6], 3)
display_calibration <- data.frame(
  Risk_group = as.character(calibration$Risk_group),
  N = calibration$N,
  Expected_events = round(calibration$Expected_events, 1),
  Observed_events = calibration$Events,
  Mean_predicted = format_percent(calibration$predicted),
  Observed_rate = format_percent(calibration$observed)
)
display_thresholds <- data.frame(
  Threshold = format_percent(threshold_table$Threshold, 0),
  Flagged = threshold_table$Flagged,
  Flagged_rate = format_percent(threshold_table$Flagged_rate),
  Sensitivity = format_percent(threshold_table$Sensitivity),
  Specificity = format_percent(threshold_table$Specificity),
  PPV = format_percent(threshold_table$PPV),
  NPV = format_percent(threshold_table$NPV)
)

summary_lines <- c(
  "# Clinical Risk Modeling with GLMs",
  "",
  "The analysis compares a staged sequence of interpretable logistic regression models, selects the prediction model by repeated-CV log loss, and uses calibration and threshold checks to evaluate probability-scale behavior.",
  "",
  "## Selected Model",
  "",
  paste0("- Selected GLM: ", selected_model_name),
  paste0("- Repeated-CV log loss: ", format_num(model_comparison$LogLoss[1])),
  paste0("- Repeated-CV Brier score: ", format_num(model_comparison$Brier[1])),
  paste0("- Repeated-CV AUC: ", format_num(model_comparison$AUC[1])),
  paste0("- Best tree benchmark log loss: ", format_num(tree_comparison$LogLoss[1])),
  "",
  "## Candidate GLM Comparison",
  "",
  write_markdown_table(display_model),
  "",
  "## Top Tree Benchmark Settings",
  "",
  write_markdown_table(display_tree),
  "",
  "## Calibration",
  "",
  write_markdown_table(display_calibration),
  "",
  "## Threshold Operating Characteristics",
  "",
  write_markdown_table(display_thresholds),
  "",
  "## Public-Safe Interpretation",
  "",
  "The selected GLM is used as the primary prediction model. The fuller clinical model is retained as a sensitivity lens for interpretation even when it is not selected by the primary prediction metric."
)
writeLines(summary_lines, "reports/clinical_summary.md")

message("Clinical risk GLM analysis complete.")
