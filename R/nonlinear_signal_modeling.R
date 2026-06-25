ensure_dir <- function(path) {
  if (!dir.exists(path)) {
    dir.create(path, recursive = TRUE, showWarnings = FALSE)
  }
}

rmse <- function(actual, predicted) {
  sqrt(mean((actual - predicted)^2))
}

model_r2 <- function(fit) {
  summary(fit)$r.squared
}

write_markdown_table <- function(data) {
  header <- paste(names(data), collapse = " | ")
  divider <- paste(rep("---", ncol(data)), collapse = " | ")
  rows <- apply(data, 1, function(row) paste(row, collapse = " | "))
  paste(c(paste0("| ", header, " |"), paste0("| ", divider, " |"), paste0("| ", rows, " |")), collapse = "\n")
}

ensure_dir("figures")
ensure_dir("reports")

data <- read.csv("data/public/nonlinear_signal_public.csv")
names(data) <- c("x", "y")

set.seed(53602)
kernel_x <- c(0.1, 1)
boot_reps <- 500
boot_preds <- matrix(NA_real_, nrow = boot_reps, ncol = length(kernel_x))

for (b in seq_len(boot_reps)) {
  idx <- sample(seq_len(nrow(data)), replace = TRUE)
  fit_b <- ksmooth(data$x[idx], data$y[idx], kernel = "normal", bandwidth = 0.2, x.points = kernel_x)
  boot_preds[b, ] <- fit_b$y
}

kernel_fit <- ksmooth(data$x, data$y, kernel = "normal", bandwidth = 0.2, x.points = kernel_x)
kernel_ci <- apply(boot_preds, 2, quantile, probs = c(0.025, 0.975), na.rm = TRUE)
kernel_results <- data.frame(
  distance = kernel_x,
  fit = kernel_fit$y,
  lower_95 = kernel_ci[1, ],
  upper_95 = kernel_ci[2, ]
)

degrees <- 1:30
poly_results <- data.frame(
  model = paste0("polynomial_degree_", degrees),
  family = "polynomial",
  degree = degrees,
  r_squared = NA_real_,
  adjusted_r_squared = NA_real_,
  aic = NA_real_,
  bic = NA_real_
)

for (i in seq_along(degrees)) {
  fit <- lm(y ~ poly(x, degrees[i], raw = TRUE), data = data)
  smry <- summary(fit)
  poly_results$r_squared[i] <- smry$r.squared
  poly_results$adjusted_r_squared[i] <- smry$adj.r.squared
  poly_results$aic[i] <- AIC(fit)
  poly_results$bic[i] <- BIC(fit)
}

poly_results$incremental_r_squared <- c(NA_real_, diff(poly_results$r_squared))
best_poly <- poly_results[which.min(poly_results$bic), ]

sin_freqs <- seq(1.7, 3.0, by = 0.01)
sin_results <- data.frame(
  model = paste0("sinusoidal_w_", sprintf("%.2f", sin_freqs)),
  family = "sinusoidal",
  degree = NA_integer_,
  frequency = sin_freqs,
  harmonics = 1L,
  r_squared = NA_real_,
  adjusted_r_squared = NA_real_,
  aic = NA_real_,
  bic = NA_real_
)

for (i in seq_along(sin_freqs)) {
  w <- sin_freqs[i]
  fit <- lm(
    y ~ x + sin(w * x) + cos(w * x) +
      x:sin(w * x) + x:cos(w * x) +
      I(x^2):sin(w * x) + I(x^2):cos(w * x) +
      I(x^3):sin(w * x) + I(x^3):cos(w * x),
    data = data
  )
  smry <- summary(fit)
  sin_results$r_squared[i] <- smry$r.squared
  sin_results$adjusted_r_squared[i] <- smry$adj.r.squared
  sin_results$aic[i] <- AIC(fit)
  sin_results$bic[i] <- BIC(fit)
}

build_fourier_formula <- function(harmonics, frequency) {
  rhs <- "x"
  for (k in seq_len(harmonics)) {
    rhs <- c(
      rhs,
      paste0("sin(", k, " * ", frequency, " * x)"),
      paste0("cos(", k, " * ", frequency, " * x)"),
      paste0("x:sin(", k, " * ", frequency, " * x)"),
      paste0("x:cos(", k, " * ", frequency, " * x)")
    )
  }
  as.formula(paste("y ~", paste(rhs, collapse = " + ")))
}

harmonics_grid <- 1:6
freq_grid <- seq(1.6, 2.8, by = 0.02)
fourier_results <- data.frame()

for (harmonics in harmonics_grid) {
  for (frequency in freq_grid) {
    fit <- try(lm(build_fourier_formula(harmonics, frequency), data = data), silent = TRUE)
    if (!inherits(fit, "try-error")) {
      smry <- summary(fit)
      fourier_results <- rbind(
        fourier_results,
        data.frame(
          model = paste0("fourier_k", harmonics, "_w", sprintf("%.2f", frequency)),
          family = "fourier",
          degree = NA_integer_,
          frequency = frequency,
          harmonics = harmonics,
          r_squared = smry$r.squared,
          adjusted_r_squared = smry$adj.r.squared,
          aic = AIC(fit),
          bic = BIC(fit)
        )
      )
    }
  }
}

best_fourier <- fourier_results[which.min(fourier_results$bic), ]
best_fourier_fit <- lm(build_fourier_formula(best_fourier$harmonics, best_fourier$frequency), data = data)
fourier_pred_10 <- predict(best_fourier_fit, newdata = data.frame(x = 10), interval = "confidence")
kernel_output <- data.frame(
  distance = kernel_results$distance,
  fit = round(kernel_results$fit, 3),
  lower_95 = round(kernel_results$lower_95, 3),
  upper_95 = round(kernel_results$upper_95, 3)
)

model_search <- rbind(
  data.frame(
    model = poly_results$model,
    family = poly_results$family,
    degree = poly_results$degree,
    frequency = NA_real_,
    harmonics = NA_integer_,
    r_squared = poly_results$r_squared,
    adjusted_r_squared = poly_results$adjusted_r_squared,
    aic = poly_results$aic,
    bic = poly_results$bic
  ),
  sin_results
)
write.csv(model_search, "reports/nonlinear_model_search.csv", row.names = FALSE)
write.csv(fourier_results, "reports/nonlinear_fourier_grid.csv", row.names = FALSE)
write.csv(kernel_output, "reports/nonlinear_kernel_estimates.csv", row.names = FALSE)

png("figures/nonlinear_shape.png", width = 1200, height = 800, res = 150)
plot(data$x, data$y, pch = 19, col = "#284B6388", xlab = "Distance", ylab = "Response", main = "Observed Nonlinear Signal")
lines(ksmooth(data$x, data$y, kernel = "normal", bandwidth = 0.2), col = "#A23E48", lwd = 3)
legend("topleft", legend = c("Observed", "Kernel smooth"), pch = c(19, NA), lty = c(NA, 1), col = c("#284B6388", "#A23E48"), lwd = c(NA, 3), bty = "n")
dev.off()

png("figures/nonlinear_polynomial_path.png", width = 1500, height = 600, res = 150)
par(mfrow = c(1, 3), mar = c(4.4, 4.4, 3, 1))
plot(poly_results$degree, poly_results$r_squared, type = "b", pch = 19, col = "#284B63", xlab = "Polynomial degree", ylab = "R-squared", main = "Fit by Degree")
plot(poly_results$degree, poly_results$incremental_r_squared, type = "b", pch = 19, col = "#A23E48", xlab = "Polynomial degree", ylab = "Incremental R-squared", main = "Marginal Gain")
plot(poly_results$degree, poly_results$bic, type = "b", pch = 19, col = "#2F6F4E", xlab = "Polynomial degree", ylab = "BIC", main = "Complexity Penalty")
par(mfrow = c(1, 1))
dev.off()

grid_x <- seq(min(data$x), 10, length.out = 900)
grid_pred <- predict(best_fourier_fit, newdata = data.frame(x = grid_x))

png("figures/nonlinear_fourier_fit.png", width = 1200, height = 800, res = 150)
plot(data$x, data$y, pch = 19, col = "#284B6388", xlim = c(min(data$x), 10), ylim = range(c(data$y, grid_pred)), xlab = "Distance", ylab = "Response", main = "Selected Fourier-Series Model")
lines(grid_x, grid_pred, col = "#A23E48", lwd = 3)
abline(v = max(data$x), lty = 2, col = "#555555")
abline(v = 10, lty = 2, col = "#D96C06")
legend("topleft", legend = c("Observed range boundary", "Extrapolation target"), lty = 2, col = c("#555555", "#D96C06"), bty = "n")
dev.off()

png("figures/nonlinear_diagnostics.png", width = 1200, height = 900, res = 150)
par(mfrow = c(2, 2))
plot(best_fourier_fit)
par(mfrow = c(1, 1))
dev.off()

summary_table <- data.frame(
  Metric = c(
    "Rows",
    "Observed distance range",
    "Polynomial degree selected by BIC",
    "Fourier harmonics selected by BIC",
    "Fourier frequency selected by BIC",
    "Fourier adjusted R-squared",
    "Fourier RMSE",
    "Estimated mean response at distance 10"
  ),
  Value = c(
    nrow(data),
    paste0(round(min(data$x), 2), " to ", round(max(data$x), 2)),
    best_poly$degree,
    best_fourier$harmonics,
    round(best_fourier$frequency, 3),
    round(best_fourier$adjusted_r_squared, 3),
    round(rmse(data$y, fitted(best_fourier_fit)), 3),
    paste0(
      round(fourier_pred_10[1, "fit"], 3),
      " (95% CI ",
      round(fourier_pred_10[1, "lwr"], 3),
      " to ",
      round(fourier_pred_10[1, "upr"], 3),
      ")"
    )
  )
)

summary_lines <- c(
  "# Nonlinear Signal Modeling and Extrapolation",
  "",
  "The analysis compares nonparametric smoothing, polynomial regression, sinusoidal regression, and Fourier-series regression for a nonlinear oscillatory signal.",
  "",
  "## Key Results",
  "",
  write_markdown_table(summary_table),
  "",
  "## Kernel Estimates",
  "",
  write_markdown_table(kernel_output),
  "",
  "## Public-Safe Interpretation",
  "",
  "The selected Fourier-series model provides the strongest complexity-penalized parametric description among the searched candidates. The extrapolated estimate at distance 10 is still treated cautiously because it is outside the observed range."
)
writeLines(summary_lines, "reports/nonlinear_summary.md")

message("Nonlinear signal analysis complete.")

