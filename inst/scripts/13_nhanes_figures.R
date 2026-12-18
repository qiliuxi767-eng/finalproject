library(ggplot2)

# Create the output directory.
dir.create(
  "inst/figures",
  recursive = TRUE,
  showWarnings = FALSE
)


# Figure 1: Obesity prevalence by income and sex

income_data <- read.csv(
  "inst/results/nhanes_income_sex.csv"
)

income_data$income_group <- factor(
  income_data$income_group,
  levels = c("Low", "Middle", "High")
)

income_data$Sex <- factor(
  income_data$Sex,
  levels = c("female", "male"),
  labels = c("Female", "Male")
)

p1 <- ggplot(
  income_data,
  aes(
    x = income_group,
    y = obesity_pct,
    fill = Sex
  )
) +
  geom_col(
    position = position_dodge(width = 0.75),
    width = 0.65
  ) +
  geom_text(
    aes(label = sprintf("%.1f%%", obesity_pct)),
    position = position_dodge(width = 0.75),
    vjust = -0.4,
    size = 4
  ) +
  scale_fill_manual(
    values = c(
      "Female" = "#236B83",
      "Male" = "#B75D3B"
    )
  ) +
  scale_y_continuous(
    limits = c(0, 55),
    breaks = seq(0, 50, 10),
    labels = function(x) paste0(x, "%"),
    expand = c(0, 0)
  ) +
  scale_x_discrete(
    labels = c(
      "Low" = "Low\n(PIR ≤ 1.30)",
      "Middle" = "Middle\n(1.30 < PIR ≤ 3.50)",
      "High" = "High\n(PIR > 3.50)"
    )
  ) +
  labs(
    title = "Obesity Prevalence by Income Group and Sex",
    subtitle = "Adults aged 20 years or older, NHANES 2009–2012",
    x = "Family income-to-poverty ratio (PIR)",
    y = "Obesity prevalence",
    fill = NULL,
    caption = "Source: NHANES teaching dataset, 2009–2012 (n = 4,206)"
  ) +
  theme_minimal(base_size = 13) +
  theme(
    legend.position = "top",
    plot.title = element_text(face = "bold"),
    panel.grid.major.x = element_blank(),
    panel.grid.minor = element_blank(),
    plot.caption = element_text(
      color = "grey40",
      hjust = 0
    )
  )

ggsave(
  "inst/figures/nhanes_obesity_income.png",
  plot = p1,
  width = 8,
  height = 5,
  dpi = 300
)


# Figure 2: ROC curves for three classifiers

roc_data <- read.csv(
  "inst/results/nhanes_all_roc.csv"
)

model_results <- read.csv(
  "inst/results/nhanes_all_models.csv"
)

# Define the order of models.
model_order <- c(
  "Logistic Regression",
  "Random Forest",
  "RBF SVM"
)

roc_data$Model <- factor(
  roc_data$Model,
  levels = model_order
)

# Validate the ROC data.
stopifnot(
  nrow(model_results) == 3,
  !anyNA(roc_data),
  all(roc_data$FPR >= 0 & roc_data$FPR <= 1),
  all(roc_data$TPR >= 0 & roc_data$TPR <= 1)
)

# Generate legend labels from the actual AUC results.
model_labels <- setNames(
  sprintf(
    "%s (AUC = %.3f)",
    model_results$Model,
    model_results$Test_AUC
  ),
  model_results$Model
)

# Plot the ROC curves.
p2 <- ggplot(
  roc_data,
  aes(
    x = FPR,
    y = TPR,
    color = Model,
    linetype = Model
  )
) +
  geom_abline(
    intercept = 0,
    slope = 1,
    linetype = "dotted",
    color = "grey50",
    linewidth = 0.8
  ) +
  geom_path(
    linewidth = 0.9
  ) +
  scale_color_manual(
    values = c(
      "Logistic Regression" = "#236B83",
      "Random Forest" = "#54865D",
      "RBF SVM" = "#B75D3B"
    ),
    labels = model_labels
  ) +
  scale_linetype_manual(
    values = c(
      "Logistic Regression" = "solid",
      "Random Forest" = "longdash",
      "RBF SVM" = "dashed"
    ),
    labels = model_labels
  ) +
  scale_x_continuous(
    breaks = seq(0, 1, 0.2),
    limits = c(0, 1),
    expand = c(0, 0)
  ) +
  scale_y_continuous(
    breaks = seq(0, 1, 0.2),
    limits = c(0, 1),
    expand = c(0, 0)
  ) +
  coord_equal() +
  labs(
    title = "ROC Curves for Obesity Classification",
    subtitle = "Held-out test set (n = 842)",
    x = "False positive rate (1 − Specificity)",
    y = "True positive rate (Sensitivity)",
    color = NULL,
    linetype = NULL,
    caption = "Source: NHANES teaching dataset, 2009–2012"
  ) +
  theme_minimal(base_size = 13) +
  theme(
    legend.position = "bottom",
    legend.text = element_text(size = 10),
    plot.title = element_text(face = "bold"),
    panel.grid.minor = element_blank(),
    plot.caption = element_text(
      color = "grey40",
      hjust = 0
    )
  ) +
  guides(
    color = guide_legend(nrow = 3),
    linetype = guide_legend(nrow = 3)
  )

ggsave(
  "inst/figures/nhanes_roc.png",
  plot = p2,
  width = 8,
  height = 7,
  dpi = 300
)

print("Both NHANES figures saved successfully.")