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

# Select singleton live births.
dbExecute(con, "
  CREATE VIEW singletons AS
  SELECT *
  FROM births
  WHERE DPLURAL = '1'
")

# Define the primary analytical cohort.
dbExecute(con, "
  CREATE VIEW primary_cohort AS
  SELECT *,
    CASE
      WHEN CAST(DBWT AS INTEGER) < 2500 THEN 1
      ELSE 0
    END AS LBW,

    CASE
      WHEN CAST(MAGER AS INTEGER) < 20 THEN 'Under 20'
      WHEN CAST(MAGER AS INTEGER) BETWEEN 20 AND 24 THEN '20-24'
      WHEN CAST(MAGER AS INTEGER) BETWEEN 25 AND 29 THEN '25-29'
      WHEN CAST(MAGER AS INTEGER) BETWEEN 30 AND 34 THEN '30-34'
      WHEN CAST(MAGER AS INTEGER) BETWEEN 35 AND 39 THEN '35-39'
      WHEN CAST(MAGER AS INTEGER) >= 40 THEN '40+'
    END AS age_group

  FROM singletons
  WHERE CAST(MAGER AS INTEGER) BETWEEN 12 AND 50
    AND CAST(DBWT AS INTEGER) BETWEEN 227 AND 8165
")

# Select complete cases for regression analysis.
dbExecute(con, "
  CREATE VIEW regression_cohort AS
  SELECT *
  FROM primary_cohort
  WHERE CAST(MRACEHISP AS INTEGER) BETWEEN 1 AND 7
    AND CAST(MEDUC AS INTEGER) BETWEEN 1 AND 8
    AND F_MEDUC = '1'
    AND CAST(LBO_REC AS INTEGER) BETWEEN 1 AND 8
    AND SEX IN ('M', 'F')
")

# Select records with valid gestational age.
dbExecute(con, "
  CREATE VIEW sensitivity_cohort AS
  SELECT *
  FROM regression_cohort
  WHERE CAST(OEGest_Comb AS INTEGER) BETWEEN 17 AND 47
")

# Summarize sequential cohort exclusions.
cohort_flow <- dbGetQuery(con, "
  SELECT 1 AS step, 'All live births' AS stage,
         COUNT(*) AS n FROM births
  UNION ALL
  SELECT 2, 'Singleton live births',
         COUNT(*) FROM singletons
  UNION ALL
  SELECT 3, 'Valid maternal age and birth weight',
         COUNT(*) FROM primary_cohort
  UNION ALL
  SELECT 4, 'Complete regression covariates',
         COUNT(*) FROM regression_cohort
  UNION ALL
  SELECT 5, 'Valid gestational age',
         COUNT(*) FROM sensitivity_cohort
  ORDER BY step
")

cohort_flow$excluded <- c(
  NA,
  -diff(cohort_flow$n)
)

cohort_flow$retained_pct <- round(
  100 * cohort_flow$n / cohort_flow$n[1],
  2
)

print(cohort_flow)

# Calculate overall low birth weight prevalence.
lbw_summary <- dbGetQuery(con, "
  SELECT
    COUNT(*) AS total_births,
    SUM(LBW) AS lbw_births,
    ROUND(100.0 * AVG(LBW), 3) AS lbw_percentage
  FROM primary_cohort
")

print(lbw_summary)

# Calculate age-specific low birth weight prevalence.
age_summary <- dbGetQuery(con, "
  SELECT
    age_group,
    COUNT(*) AS total_births,
    SUM(LBW) AS lbw_births,
    ROUND(100.0 * AVG(LBW), 3) AS lbw_percentage
  FROM primary_cohort
  GROUP BY age_group
  ORDER BY MIN(CAST(MAGER AS INTEGER))
")

print(age_summary)

# Validate cohort counts.
stopifnot(
  all(diff(cohort_flow$n) <= 0),
  sum(age_summary$total_births) == lbw_summary$total_births,
  sum(age_summary$lbw_births) == lbw_summary$lbw_births,
  nrow(age_summary) == 6
)

# Save aggregate results for website reporting.
dir.create(
  "inst/results",
  recursive = TRUE,
  showWarnings = FALSE
)

write.csv(
  cohort_flow,
  "inst/results/cohort_flow.csv",
  row.names = FALSE
)

write.csv(
  lbw_summary,
  "inst/results/lbw_summary.csv",
  row.names = FALSE
)

write.csv(
  age_summary,
  "inst/results/age_summary.csv",
  row.names = FALSE
)

dbDisconnect(con, shutdown = TRUE)
