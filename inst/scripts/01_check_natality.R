# Locate the extracted 2025 Natality file.
natality_file <- file.path(
  Sys.getenv("NATALITY_DIR", unset = "../.."),
  "Nat2025PublicUS.c20260624.r20260922.txt"
)

stopifnot(file.exists(natality_file))

# Check the record length and line endings.
nchsNatality::check_natality_file(natality_file)

# Read maternal age and birth weight for the first 1,000 records.
births_preview <- nchsNatality::read_natality(
  file = natality_file,
  cols = c("MAGER", "DBWT"),
  n_max = 1000
)

print(dim(births_preview))
str(births_preview)
print(summary(births_preview))

# Check all variables required for the proposed analysis.
analysis_vars <- c(
  "DOB_YY",
  "DOB_MM",
  "MAGER",
  "DPLURAL",
  "DBWT",
  "MRACEHISP",
  "MEDUC",
  "F_MEDUC",
  "DMAR",
  "LBO_REC",
  "SEX",
  "OEGest_Comb"
)

births_check <- nchsNatality::read_natality(
  file = natality_file,
  cols = analysis_vars,
  n_max = 1000
)

print(dim(births_check))
str(births_check)
print(summary(births_check))
