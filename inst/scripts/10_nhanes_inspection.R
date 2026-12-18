library(NHANES)

# Load the NHANES teaching dataset.
data("NHANES")

df <- NHANES

# Inspect dataset dimensions.
print(dim(df))

# Check survey cycles.
print(table(df$SurveyYr, useNA = "ifany"))

# Examine repeated participant IDs.
cat("\nTotal observations:", nrow(df), "\n")
cat("Unique participant IDs:", length(unique(df$ID)), "\n")
cat("Duplicate rows by ID:", sum(duplicated(df$ID)), "\n")

# Examine the frequency of repeated IDs.
print(table(table(df$ID)))

# Select adult participants.
adults <- subset(df, Age >= 20)

cat("\nAdult observations:", nrow(adults), "\n")
cat("Unique adult IDs:", length(unique(adults$ID)), "\n")

# Select variables required for analysis.
analysis_vars <- c(
  "ID",
  "SurveyYr",
  "Age",
  "Sex",
  "Gender",
  "Race1",
  "Poverty",
  "BMI",
  "PregnantNow"
)

# Inspect variable types and distributions.
print(summary(adults[, analysis_vars]))

# Compare sex and gender variables.
print(
  table(
    adults$Sex,
    adults$Gender,
    useNA = "ifany"
  )
)

# Examine pregnancy status.
print(
  table(
    adults$PregnantNow,
    useNA = "ifany"
  )
)

# Examine race and ethnicity categories.
print(
  table(
    adults$Race1,
    useNA = "ifany"
  )
)

# Summarize missing values.
missing_summary <- data.frame(
  variable = analysis_vars,
  missing_n = colSums(is.na(adults[, analysis_vars])),
  missing_pct = round(
    colMeans(is.na(adults[, analysis_vars])) * 100,
    2
  ),
  row.names = NULL
)

print(missing_summary)

# Inspect the income-to-poverty ratio.
print(summary(adults$Poverty))

# Inspect BMI distribution.
print(summary(adults$BMI))