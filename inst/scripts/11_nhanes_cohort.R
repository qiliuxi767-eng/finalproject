library(NHANES)
library(dplyr)

# Load the NHANES teaching dataset.
data("NHANES")

# Select adult participants and relevant variables.
adults <- NHANES %>%
  filter(Age >= 20) %>%
  select(
    ID, SurveyYr, Age, Sex, Race1,
    Poverty, BMI, PregnantNow
  )

# Check whether repeated IDs have consistent records.
id_check <- adults %>%
  distinct() %>%
  count(ID) %>%
  filter(n > 1)

print(id_check)

stopifnot(nrow(id_check) == 0)

# Retain one record per participant.
unique_adults <- adults %>%
  distinct(ID, .keep_all = TRUE)

# Exclude participants with known current pregnancy.
eligible_adults <- unique_adults %>%
  filter(
    is.na(PregnantNow) |
      PregnantNow != "Yes"
  )

# Examine missingness after deduplication.
print(
  colSums(is.na(eligible_adults))
)

# Restrict analysis to complete records.
analysis_data <- eligible_adults %>%
  filter(
    !is.na(Poverty),
    !is.na(BMI),
    !is.na(Age),
    !is.na(Sex),
    !is.na(Race1)
  ) %>%
  mutate(
    obesity = if_else(BMI >= 30, 1L, 0L),

    income_group = case_when(
      Poverty <= 1.30 ~ "Low",
      Poverty <= 3.50 ~ "Middle",
      Poverty > 3.50 ~ "High"
    ),

    income_group = factor(
      income_group,
      levels = c("Low", "Middle", "High")
    )
  )

# Validate the analytical dataset.
stopifnot(
  anyDuplicated(analysis_data$ID) == 0,
  !anyNA(analysis_data$income_group),
  !anyNA(analysis_data$obesity)
)

# Summarize cohort construction.
cohort_flow <- data.frame(
  stage = c(
    "Original NHANES observations",
    "Adults aged 20 years or older",
    "Unique adult participants",
    "Known pregnancies excluded",
    "Complete analytical sample"
  ),

  n = c(
    nrow(NHANES),
    nrow(adults),
    nrow(unique_adults),
    nrow(eligible_adults),
    nrow(analysis_data)
  )
)

cohort_flow$excluded <- c(
  NA,
  -diff(cohort_flow$n)
)

print(cohort_flow)

# Calculate overall obesity prevalence.
overall_summary <- analysis_data %>%
  summarise(
    total = n(),
    obesity_cases = sum(obesity),
    obesity_pct = 100 * mean(obesity),
    mean_age = mean(Age),
    mean_BMI = mean(BMI),
    mean_Poverty = mean(Poverty)
  )

print(overall_summary)

# Summarize obesity prevalence by income group.
income_summary <- analysis_data %>%
  group_by(income_group) %>%
  summarise(
    total = n(),
    obesity_cases = sum(obesity),
    obesity_pct = 100 * mean(obesity),
    .groups = "drop"
  )

print(income_summary)

# Summarize obesity prevalence by income group and sex.
sex_income_summary <- analysis_data %>%
  group_by(Sex, income_group) %>%
  summarise(
    total = n(),
    obesity_cases = sum(obesity),
    obesity_pct = 100 * mean(obesity),
    .groups = "drop"
  )

print(sex_income_summary)

# Save aggregate results.
dir.create(
  "inst/results",
  recursive = TRUE,
  showWarnings = FALSE
)

write.csv(
  cohort_flow,
  "inst/results/nhanes_cohort_flow.csv",
  row.names = FALSE
)

write.csv(
  overall_summary,
  "inst/results/nhanes_overall.csv",
  row.names = FALSE
)

write.csv(
  income_summary,
  "inst/results/nhanes_income.csv",
  row.names = FALSE
)

write.csv(
  sex_income_summary,
  "inst/results/nhanes_income_sex.csv",
  row.names = FALSE
)