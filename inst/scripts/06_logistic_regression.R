library(DBI)
library(duckdb)

# Locate the Parquet dataset.
data_dir <- file.path(
  Sys.getenv("NATALITY_DIR", unset = "../..")
)

parquet_path <- file.path(
  data_dir,
  "natality_2025_parquet",
  "*.parquet"
)

# Connect to DuckDB.
con <- dbConnect(duckdb(shared_home = FALSE))

dbExecute(
  con,
  sprintf(
    "CREATE VIEW births AS
     SELECT * FROM read_parquet('%s')",
    parquet_path
  )
)

# Aggregate records with identical predictor values.
model_data <- dbGetQuery(con, "
  SELECT
    CASE
      WHEN CAST(MAGER AS INTEGER) < 20 THEN 'Under 20'
      WHEN CAST(MAGER AS INTEGER) <= 24 THEN '20-24'
      WHEN CAST(MAGER AS INTEGER) <= 29 THEN '25-29'
      WHEN CAST(MAGER AS INTEGER) <= 34 THEN '30-34'
      WHEN CAST(MAGER AS INTEGER) <= 39 THEN '35-39'
      ELSE '40+'
    END AS age_group,

    MRACEHISP AS race_ethnicity,
    MEDUC AS education,
    LBO_REC AS birth_order,
    SEX AS infant_sex,
    CAST(OEGest_Comb AS INTEGER) AS gest_age,

    COUNT(*) AS n,

    SUM(
      CASE WHEN CAST(DBWT AS INTEGER) < 2500
      THEN 1 ELSE 0 END
    ) AS lbw

  FROM births

  WHERE DPLURAL = '1'
    AND CAST(MAGER AS INTEGER) BETWEEN 12 AND 50
    AND CAST(DBWT AS INTEGER) BETWEEN 227 AND 8165
    AND CAST(MRACEHISP AS INTEGER) BETWEEN 1 AND 7
    AND CAST(MEDUC AS INTEGER) BETWEEN 1 AND 8
    AND F_MEDUC = '1'
    AND CAST(LBO_REC AS INTEGER) BETWEEN 1 AND 8
    AND SEX IN ('M', 'F')

  GROUP BY ALL
")

dbDisconnect(con, shutdown = TRUE)

# Validate the regression sample size.
stopifnot(sum(model_data$n) == 3414673)

# Define categorical predictors.
model_data$age_group <- factor(
  model_data$age_group,
  levels = c(
    "25-29", "Under 20", "20-24",
    "30-34", "35-39", "40+"
  )
)

model_data$race_ethnicity <- factor(model_data$race_ethnicity)
model_data$education <- factor(model_data$education)
model_data$birth_order <- factor(model_data$birth_order)
model_data$infant_sex <- factor(model_data$infant_sex)

# Model 1: Unadjusted logistic regression.
model1 <- glm(
  cbind(lbw, n - lbw) ~ age_group,
  family = binomial(),
  data = model_data
)

# Model 2: Adjusted logistic regression.
model2 <- glm(
  cbind(lbw, n - lbw) ~ age_group +
    race_ethnicity +
    education +
    birth_order +
    infant_sex,
  family = binomial(),
  data = model_data
)

# Restrict sensitivity analysis to valid gestational ages.
sensitivity_data <- subset(
  model_data,
  gest_age >= 17 & gest_age <= 47
)

stopifnot(sum(sensitivity_data$n) == 3413512)

# Refit the adjusted model on the sensitivity sample.
model2_sensitivity <- glm(
  formula(model2),
  family = binomial(),
  data = sensitivity_data
)

# Additional adjustment for gestational age.
 model3 <- glm(
  cbind(lbw, n - lbw) ~ age_group +
    race_ethnicity +
    education +
    birth_order +
    infant_sex +
    factor(gest_age),
  family = binomial(),
  data = sensitivity_data
)

# Check model convergence.
stopifnot(
  model1$converged,
  model2$converged,
  model2_sensitivity$converged,
  model3$converged
)

# Extract odds ratios and 95% Wald confidence intervals.
extract_or <- function(model, model_name) {

  estimates <- coef(summary(model))

  age_rows <- grep(
    "^age_group",
    rownames(estimates)
  )

  beta <- estimates[age_rows, "Estimate"]
  se <- estimates[age_rows, "Std. Error"]

  data.frame(
    model = model_name,
    age_group = sub("^age_group", "", names(beta)),
    OR = exp(beta),
    lower_ci = exp(beta - 1.96 * se),
    upper_ci = exp(beta + 1.96 * se),
    row.names = NULL
  )
}

# Combine results.
regression_results <- rbind(
  extract_or(model1, "Unadjusted"),
  extract_or(model2, "Adjusted"),
  extract_or(model2_sensitivity, "Adjusted restricted"),
  extract_or(model3, "Gestational age adjusted")
)

stopifnot(
  nrow(regression_results) == 20,
  all(is.finite(regression_results$OR))
)

print(regression_results, digits = 4)

# Save aggregate regression results.
write.csv(
  regression_results,
  "inst/results/regression_results.csv",
  row.names = FALSE
)
