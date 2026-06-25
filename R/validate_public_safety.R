required_paths <- c(
  "README.md",
  "Makefile",
  "docs/skills-index.md",
  "docs/public-safety.md",
  "data/public/nonlinear_signal_public.csv",
  "data/public/clinical_risk_public.csv",
  "projects/nonlinear-signal-modeling/README.md",
  "projects/clinical-risk-glm/README.md",
  "reports/nonlinear_summary.md",
  "reports/clinical_summary.md"
)

missing_paths <- required_paths[!file.exists(required_paths)]
if (length(missing_paths) > 0) {
  stop("Missing required public artifact(s): ", paste(missing_paths, collapse = ", "), call. = FALSE)
}

clinical <- read.csv("data/public/clinical_risk_public.csv", check.names = FALSE)
expected_clinical_cols <- c(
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

if (!identical(names(clinical), expected_clinical_cols)) {
  stop("clinical_risk_public.csv does not match the required sanitized schema.", call. = FALSE)
}

public_data_files <- list.files("data/public", full.names = FALSE)
allowed_data_files <- c("README.md", "nonlinear_signal_public.csv", "clinical_risk_public.csv")
unexpected_data_files <- setdiff(public_data_files, allowed_data_files)
if (length(unexpected_data_files) > 0) {
  stop("Unexpected file(s) in data/public: ", paste(unexpected_data_files, collapse = ", "), call. = FALSE)
}

blocked_binary <- list.files(
  ".",
  pattern = "\\.(pdf|docx|pptx|xlsx|rds|RData)$",
  recursive = TRUE,
  ignore.case = TRUE
)
if (length(blocked_binary) > 0) {
  stop("Blocked binary/private-source artifact(s): ", paste(blocked_binary, collapse = ", "), call. = FALSE)
}

text_files <- list.files(
  ".",
  pattern = "\\.(R|r|md|csv|txt|html|json|yml|yaml)$|^Makefile$|^LICENSE$",
  recursive = TRUE,
  full.names = TRUE,
  ignore.case = TRUE
)
text_files <- text_files[!grepl("^\\./\\.git/", text_files)]
text_files <- text_files[!grepl("R/validate_public_safety\\.R$", text_files)]

patterns <- c(
  "Patient Identifier",
  "Diagnosis/ICD",
  "ICD9",
  "CPT Code",
  "Procedure",
  "Incision Start",
  "Incision Close",
  "Hospital Length",
  "Re-Admissions",
  "Final Exam",
  "Exam 1 Report",
  "Math 536 Final Exam",
  "Malcolm Reynolds",
  "Richard Webber",
  "Arizona Robbins",
  "assignment screenshot",
  "prompt specifically",
  "/Users/",
  "/home/grant/repos/private",
  "DROPBOX_API_KEY",
  "OPENAI_API_KEY",
  "MATHPIX_APP_KEY",
  "MATHPIX_APP_ID",
  "api[_ -]?key",
  "secret",
  "password",
  "credential",
  "sk-[A-Za-z0-9_-]{20,}"
)

findings <- data.frame(file = character(), pattern = character(), stringsAsFactors = FALSE)
for (file in text_files) {
  lines <- readLines(file, warn = FALSE)
  content <- paste(lines, collapse = "\n")
  for (pattern in patterns) {
    if (grepl(pattern, content, ignore.case = TRUE, perl = TRUE)) {
      findings <- rbind(findings, data.frame(file = file, pattern = pattern))
    }
  }
}

if (nrow(findings) > 0) {
  print(findings, row.names = FALSE)
  stop("Public-safety validation failed.", call. = FALSE)
}

cat("Public-safety validation passed.\n")
cat("Checked", length(text_files), "text files.\n")

