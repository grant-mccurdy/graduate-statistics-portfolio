ensure_dir <- function(path) {
  if (!dir.exists(path)) {
    dir.create(path, recursive = TRUE, showWarnings = FALSE)
  }
}

ensure_dir("data/public")

set.seed(53601)
n <- 260
x <- sort(runif(n, min = 0.05, max = 7.4))
signal <- 7.5 +
  0.65 * x +
  (1.15 + 0.32 * x) * sin(2.08 * x + 0.35) +
  0.85 * cos(4.16 * x) -
  0.45 * sin(6.24 * x)
noise_sd <- 0.55 + 0.06 * x
y <- signal + rnorm(n, mean = 0, sd = noise_sd)

nonlinear_data <- data.frame(distance = round(x, 6), response = round(y, 6))
write.csv(nonlinear_data, "data/public/nonlinear_signal_public.csv", row.names = FALSE)

clinical_path <- "data/public/clinical_risk_public.csv"
required_clinical_cols <- c(
  "leak",
  "gender",
  "bmi",
  "age",
  "race",
  "tobacco",
  "diabetes",
  "cad_pad",
  "cancer",
  "albumin_g_dl",
  "op_len_minutes"
)

if (!file.exists(clinical_path)) {
  stop(
    "Missing data/public/clinical_risk_public.csv. ",
    "This sanitized public dataset is expected to be committed with the repo.",
    call. = FALSE
  )
}

clinical_data <- read.csv(clinical_path, check.names = FALSE)
missing_cols <- setdiff(required_clinical_cols, names(clinical_data))
extra_cols <- setdiff(names(clinical_data), required_clinical_cols)

if (length(missing_cols) > 0 || length(extra_cols) > 0) {
  stop(
    "clinical_risk_public.csv has an unexpected schema. Missing: ",
    paste(missing_cols, collapse = ", "),
    "; extra: ",
    paste(extra_cols, collapse = ", "),
    call. = FALSE
  )
}

message("Public data generation and schema checks passed.")

