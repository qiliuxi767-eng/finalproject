library(DBI)
library(duckdb)

# Locate the Parquet files.
data_dir <- file.path(
  Sys.getenv("NATALITY_DIR", unset = "../..")
)

parquet_dir <- file.path(
  data_dir,
  "natality_2025_parquet"
)

# Connect to an in-memory DuckDB database.
con <- dbConnect(duckdb())

# Create a view of all Parquet files.
parquet_path <- file.path(parquet_dir, "*.parquet")

dbExecute(
  con,
  sprintf(
    "CREATE VIEW births AS
     SELECT * FROM read_parquet('%s')",
    parquet_path
  )
)

# Check the total number of records.
dbGetQuery(con, "
  SELECT COUNT(*) AS total_births
  FROM births
")

# Check the number of variables.
print(length(dbListFields(con, "births")))

# Check the number of births by month.
dbGetQuery(con, "
  SELECT DOB_MM, COUNT(*) AS n_births
  FROM births
  GROUP BY DOB_MM
  ORDER BY DOB_MM
")

# Inspect the selected variables.
dbGetQuery(con, "
  SELECT
    MAGER, DBWT, DPLURAL,
    MRACEHISP, MEDUC, DMAR,
    LBO_REC, SEX, OEGest_Comb
  FROM births
  LIMIT 5
")


# Validate the total record count.
total_records <- dbGetQuery(con, "
  SELECT COUNT(*) AS n
  FROM births
")$n

# Calculate monthly record counts.
monthly_counts <- dbGetQuery(con, "
  SELECT DOB_MM, COUNT(*) AS n
  FROM births
  GROUP BY DOB_MM
  ORDER BY DOB_MM
")

# Count records in the original fixed-width file.
raw_file <- file.path(
  data_dir,
  "Nat2025PublicUS.c20260624.r20260922.txt"
)

raw_records <- as.numeric(
  system(
    paste("wc -l <", shQuote(raw_file)),
    intern = TRUE
  )
)

# Compare the three record counts.
validation <- data.frame(
  Source = c(
    "Original fixed-width file",
    "Parquet total",
    "Sum of monthly counts"
  ),
  Records = c(
    raw_records,
    total_records,
    sum(monthly_counts$n)
  )
)

print(validation)

# Confirm record count consistency.
stopifnot(
  raw_records == total_records,
  total_records == sum(monthly_counts$n)
)

print("Record count validation passed.")

# Verify lossless reconstruction of the original records.
verification_result <- nchsNatality::natality_verify(
  file = raw_file,
  out_dir = parquet_dir,
  con = con
)

print(verification_result)

stopifnot(verification_result)
dbDisconnect(con, shutdown = TRUE)
