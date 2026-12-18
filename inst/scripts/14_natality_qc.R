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

# Examine birth weight completeness before exclusions.
qc_table <- dbGetQuery(con, "
  WITH singleton_data AS (
    SELECT
      CAST(DOB_MM AS INTEGER) AS birth_month,

      CASE
        WHEN CAST(MAGER AS INTEGER) BETWEEN 12 AND 19
          THEN 'Under 20'
        WHEN CAST(MAGER AS INTEGER) BETWEEN 20 AND 24
          THEN '20-24'
        WHEN CAST(MAGER AS INTEGER) BETWEEN 25 AND 29
          THEN '25-29'
        WHEN CAST(MAGER AS INTEGER) BETWEEN 30 AND 34
          THEN '30-34'
        WHEN CAST(MAGER AS INTEGER) BETWEEN 35 AND 39
          THEN '35-39'
        WHEN CAST(MAGER AS INTEGER) BETWEEN 40 AND 50
          THEN '40+'
        ELSE 'Missing'
      END AS age_group,

      CAST(DBWT AS INTEGER) AS birth_weight

    FROM births
    WHERE DPLURAL = '1'
  )

  SELECT
    birth_month,
    age_group,
    COUNT(*) AS total_births,

    SUM(
      CASE
        WHEN birth_weight IS NULL
          OR birth_weight NOT BETWEEN 227 AND 8165
        THEN 1 ELSE 0
      END
    ) AS missing_weight

  FROM singleton_data

  GROUP BY birth_month, age_group
  ORDER BY birth_month, age_group
")

dbDisconnect(con, shutdown = TRUE)

# Calculate missing birth weight percentages.
qc_table$missing_pct <- round(
  100 * qc_table$missing_weight /
    qc_table$total_births,
  4
)

# Validate the QC results.
stopifnot(
  sum(qc_table$total_births) == 3510063,
  sum(qc_table$missing_weight) == 3392,
  sum(qc_table$total_births[
    qc_table$age_group == "Missing"
  ]) == 0
)

# Summarize missing birth weight by month.
monthly_qc <- aggregate(
  cbind(total_births, missing_weight) ~ birth_month,
  data = qc_table,
  FUN = sum
)

monthly_qc$missing_pct <- round(
  100 * monthly_qc$missing_weight /
    monthly_qc$total_births,
  4
)

# Summarize missing birth weight by maternal age.
age_qc <- aggregate(
  cbind(total_births, missing_weight) ~ age_group,
  data = qc_table,
  FUN = sum
)

age_qc$missing_pct <- round(
  100 * age_qc$missing_weight /
    age_qc$total_births,
  4
)

# Display results.
cat("\nMonthly quality control:\n")
print(monthly_qc)

cat("\nAge-specific quality control:\n")
print(age_qc)

cat("\nTotal singleton births:\n")
print(sum(qc_table$total_births))

cat("\nTotal missing birth weights:\n")
print(sum(qc_table$missing_weight))

# Save aggregate QC tables.
write.csv(
  qc_table,
  "inst/results/natality_qc.csv",
  row.names = FALSE
)

write.csv(
  monthly_qc,
  "inst/results/natality_monthly_qc.csv",
  row.names = FALSE
)

write.csv(
  age_qc,
  "inst/results/natality_age_qc.csv",
  row.names = FALSE
)
