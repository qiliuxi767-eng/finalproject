library(DBI)
library(duckdb)
library(splines)
library(ggplot2)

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

# Aggregate births by maternal age and adjustment variables.
spline_data <- dbGetQuery(con, "
  SELECT
    CAST(MAGER AS INTEGER) AS age,
    MRACEHISP AS race_ethnicity,
    MEDUC AS education,
    LBO_REC AS birth_order,
    SEX AS infant_sex,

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

# Verify consistency with the regression cohort.
stopifnot(sum(spline_data$n) == 3414673)

# Define categorical covariates.
spline_data$race_ethnicity <- factor(
  spline_data$race_ethnicity
)

spline_data$education <- factor(
  spline_data$education
)

spline_data$birth_order <- factor(
  spline_data$birth_order
)

spline_data$infant_sex <- factor(
  spline_data$infant_sex
)

# Model 1: Unadjusted natural cubic spline.
spline_unadjusted <- glm(
  cbind(lbw, n - lbw) ~ ns(age, df = 4),
  family = binomial(),
  data = spline_data
)

# Model 2: Adjusted natural cubic spline.
spline_adjusted <- glm(
  cbind(lbw, n - lbw) ~ ns(age, df = 4) +
    race_ethnicity +
    education +
    birth_order +
    infant_sex,
  family = binomial(),
  data = spline_data
)

# Check model convergence.
stopifnot(
  spline_unadjusted$converged,
  spline_adjusted$converged
)

# Define the age range for visualization.
age_grid <- data.frame(
  age = 15:45
)

# Predict unadjusted probabilities.
age_grid$unadjusted <- predict(
  spline_unadjusted,
  newdata = age_grid,
  type = "response"
)

# Obtain the distribution of adjustment variables.
covariate_distribution <- aggregate(
  n ~ race_ethnicity + education +
    birth_order + infant_sex,
  data = spline_data,
  FUN = sum
)

# Calculate standardized adjusted probabilities.
predict_adjusted <- function(a) {

  new_data <- covariate_distribution
  new_data$age <- a

  probabilities <- predict(
    spline_adjusted,
    newdata = new_data,
    type = "response"
  )

  weighted.mean(
    probabilities,
    w = new_data$n
  )
}

age_grid$adjusted <- vapply(
  age_grid$age,
  predict_adjusted,
  numeric(1)
)

# Convert predicted probabilities to percentages.
age_grid$unadjusted <- age_grid$unadjusted * 100
age_grid$adjusted <- age_grid$adjusted * 100

# Display predicted percentages.
print(round(age_grid, 3))

# Save prediction results.
write.csv(
  age_grid,
  "inst/results/spline_predictions.csv",
  row.names = FALSE
)

# Reshape predictions for visualization.
plot_data <- rbind(
  data.frame(
    age = age_grid$age,
    prevalence = age_grid$unadjusted,
    model = "Unadjusted"
  ),
  data.frame(
    age = age_grid$age,
    prevalence = age_grid$adjusted,
    model = "Adjusted"
  )
)

# Plot the estimated association.
p <- ggplot(
  plot_data,
  aes(
    x = age,
    y = prevalence,
    color = model,
    linetype = model
  )
) +
  geom_line(linewidth = 1.2) +
  scale_color_manual(
    values = c(
      "Unadjusted" = "#B75D3B",
      "Adjusted" = "#236B83"
    )
  ) +
  scale_linetype_manual(
    values = c(
      "Unadjusted" = "dashed",
      "Adjusted" = "solid"
    )
  ) +
  scale_x_continuous(
    breaks = seq(15, 45, 5)
  ) +
  labs(
    title = "Maternal Age and Low Birth Weight",
    subtitle = "Singleton live births in the United States, 2025",
    x = "Maternal age (years)",
    y = "Predicted probability of low birth weight (%)",
    color = NULL,
    linetype = NULL,
    caption = "Source: NCHS Natality Public-Use File, 2025"
  ) +
  theme_minimal(base_size = 13) +
  theme(
    legend.position = "top",
    plot.title = element_text(face = "bold"),
    panel.grid.minor = element_blank(),
    plot.caption = element_text(
      color = "grey40",
      hjust = 0
    )
  )

# Save the figure.
dir.create(
  "inst/figures",
  recursive = TRUE,
  showWarnings = FALSE
)

ggsave(
  "inst/figures/maternal_age_spline.png",
  plot = p,
  width = 8,
  height = 5,
  dpi = 300
)
