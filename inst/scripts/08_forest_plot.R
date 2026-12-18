library(ggplot2)

# Load regression results.
results <- read.csv(
  "inst/results/regression_results.csv"
)

# Select the two primary regression models.
forest_data <- subset(
  results,
  model %in% c("Unadjusted", "Adjusted")
)

# Arrange maternal age groups.
forest_data$age_group <- factor(
  forest_data$age_group,
  levels = c(
    "40+", "35-39", "30-34",
    "20-24", "Under 20"
  )
)

forest_data$model <- factor(
  forest_data$model,
  levels = c("Adjusted", "Unadjusted")
)

# Separate estimates from the two models.
pd <- position_dodge(width = 0.55)

# Plot odds ratios and 95% confidence intervals.
p <- ggplot(
  forest_data,
  aes(
    x = age_group,
    y = OR,
    color = model,
    shape = model
  )
) +
  geom_hline(
    yintercept = 1,
    linetype = "dashed",
    color = "grey50"
  ) +
  geom_errorbar(
    aes(
      ymin = lower_ci,
      ymax = upper_ci
    ),
    position = pd,
    width = 0.15,
    linewidth = 0.8
  ) +
  geom_point(
    position = pd,
    size = 3.2
  ) +
  coord_flip() +
  scale_y_log10(
    breaks = c(0.9, 1, 1.2, 1.4, 1.6, 1.8)
  ) +
  scale_color_manual(
    values = c(
      "Unadjusted" = "#B75D3B",
      "Adjusted" = "#236B83"
    )
  ) +
  scale_shape_manual(
    values = c(
      "Unadjusted" = 17,
      "Adjusted" = 16
    )
  ) +
  labs(
    title = "Maternal Age and Odds of Low Birth Weight",
    subtitle = "Reference group: 25–29 years",
    x = "Maternal age (years)",
    y = "Odds ratio (95% confidence interval)",
    color = NULL,
    shape = NULL,
    caption = "Source: NCHS Natality Public-Use File, 2025"
  ) +
  theme_minimal(base_size = 13) +
  theme(
    legend.position = "top",
    plot.title = element_text(face = "bold"),
    panel.grid.minor = element_blank(),
    panel.grid.major.y = element_blank(),
    plot.caption = element_text(
      color = "grey40",
      hjust = 0
    )
  )

# Save the figure.
ggsave(
  "inst/figures/maternal_age_forest.png",
  plot = p,
  width = 8,
  height = 5,
  dpi = 300
)