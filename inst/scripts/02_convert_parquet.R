# Load required packages.
library(nchsNatality)
library(duckdb)
library(DBI)

# Locate the original 2025 Natality public-use file.
data_dir <- file.path(
  Sys.getenv("NATALITY_DIR", unset = "../..")
)

natality_file <- file.path(
  data_dir,
  "Nat2025PublicUS.c20260624.r20260922.txt"
)

# Store Parquet files outside the GitHub repository.
parquet_dir <- file.path(data_dir, "natality_2025_parquet")

# Check that the source file exists.
stopifnot(file.exists(natality_file))

# Prevent accidental overwriting of existing Parquet files.
if (dir.exists(parquet_dir)) {
  stop("Output directory already exists. Check its contents first.")
}

# Record the conversion time.
start_time <- Sys.time()

# Convert the fixed-width file into compressed Parquet shards.
# Convert the fixed-width file into Parquet using nchsNatality.
nchsNatality::natality_pack(
  file = natality_file,
  out_dir = parquet_dir
)

# Report conversion time.
end_time <- Sys.time()

print(end_time - start_time)

# Inspect the generated Parquet files.
parquet_files <- list.files(
  parquet_dir,
  pattern = "\\.parquet$",
  full.names = TRUE,
  recursive = TRUE
)

print(length(parquet_files))

# Calculate total storage size in MB.
total_size_mb <- sum(file.size(parquet_files)) / 1024^2

print(total_size_mb)
