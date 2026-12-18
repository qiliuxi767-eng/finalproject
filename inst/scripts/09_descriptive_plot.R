library(ggplot2)

# Load age-specific prevalence estimates.
age_data <- read.csv(
  "inst/results/age_summary.csv"
)

overall <- read.csv(
  "inst/results/lbw_summary.csv"
)
overall$lbw_percentage <-
  100 * overall$lbw_births / overall$total_births

# Arrange maternal age groups.
age_data$age_group <- factor(
  age_data$age_group,
  levels = c(
    "Under 20", "20-24", "25-29",
    "30-34", "35-39", "40+"
  )
)

# Plot observed low birth weight prevalence.
p <- ggplot(
  age_data,
  aes(x = age_group, y = lbw_percentage)
) +
  geom_col(
    fill = "#236B83",
    width = 0.65
  ) +
  geom_hline(
    yintercept = overall$lbw_percentage,
    linetype = "dashed",
    color = "#B75D3B",
    linewidth = 0.9
  ) +
  geom_text(
    aes(label = sprintf("%.2f%%", lbw_percentage)),
    vjust = -0.2,
    size = 4
  ) +
  scale_y_continuous(
    limits = c(0, 12),
    breaks = seq(0, 12, 2),
    labels = function(x) paste0(x, "%"),
    expand = c(0, 0)
  ) +
  labs(
    title = "Low Birth Weight Prevalence by Maternal Age",
    subtitle = "Singleton live births in the United States, 2025",
    x = "Maternal age (years)",
    y = "Low birth weight prevalence",
    caption = paste0(
      "Dashed line: overall prevalence (",
      sprintf("%.2f", overall$lbw_percentage),
      "%)\nSource: NCHS Natality Public-Use File, 2025"
    )
  ) +
  theme_minimal(base_size = 13) +
  theme(
    legend.position = "none",
    plot.title = element_text(face = "bold"),
    panel.grid.major.x = element_blank(),
    panel.grid.minor = element_blank(),
    plot.caption = element_text(
      color = "grey40",
      hjust = 0
    )
  )

# Save the figure.
ggsave(
  "inst/figures/lbw_prevalence.png",
  plot = p,
  width = 8,
  height = 5,
  dpi = 300
)