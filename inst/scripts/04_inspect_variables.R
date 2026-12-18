library(DBI)
library(duckdb)

# Locate the Parquet dataset.
data_dir <- file.path(
  Sys.getenv("NATALITY_DIR", unset = "../..")
)

parquet_dir <- file.path(
  data_dir,
  "natality_2025_parquet"
)

# Establish a DuckDB connection.
con <- dbConnect(duckdb())

parquet_path <- file.path(parquet_dir, "*.parquet")

dbExecute(
  con,
  sprintf(
    "CREATE VIEW births AS
     SELECT * FROM read_parquet('%s')",
    parquet_path
  )
)

# Inspect categorical variables.
categorical_vars <- c(
  "DPLURAL",
  "MRACEHISP",
  "MEDUC",
  "F_MEDUC",
  "DMAR",
  "LBO_REC",
  "SEX"
)

for (v in categorical_vars) {

  cat("\nVariable:", v, "\n")

  query <- sprintf(
    "SELECT %s AS category,
            COUNT(*) AS n,
            ROUND(100.0 * COUNT(*) /
                  SUM(COUNT(*)) OVER (), 2) AS percentage
     FROM births
     GROUP BY %s
     ORDER BY %s",
    v, v, v
  )

  print(dbGetQuery(con, query))
}

# Inspect maternal age, birth weight and gestational age.
print(dbGetQuery(con, "
  SELECT
    MIN(CAST(MAGER AS INTEGER)) AS min_age,
    MAX(CAST(MAGER AS INTEGER)) AS max_age,
    COUNT(*) FILTER (WHERE MAGER IS NULL) AS missing_age,

    MIN(CAST(DBWT AS INTEGER)) AS min_weight,
    MAX(CAST(DBWT AS INTEGER)) AS max_weight,
    COUNT(*) FILTER (WHERE DBWT IS NULL) AS null_weight,
    COUNT(*) FILTER (
      WHERE CAST(DBWT AS INTEGER) = 9999
    ) AS unknown_weight,

    MIN(CAST(OEGest_Comb AS INTEGER)) AS min_gestation,
    MAX(CAST(OEGest_Comb AS INTEGER)) AS max_gestation,
    COUNT(*) FILTER (
      WHERE CAST(OEGest_Comb AS INTEGER) = 99
    ) AS unknown_gestation

  FROM births
"))

dbDisconnect(con, shutdown = TRUE)
