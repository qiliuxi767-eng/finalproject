library(randomForest)
library(pROC)

# Reproduce the analytical cohort.
source("inst/scripts/11_nhanes_cohort.R")

# Select the same predictors and outcome.
model_data <- analysis_data %>%
  select(ID, Poverty, Age, Sex, Race1, obesity)

stopifnot(
  nrow(model_data) == 4206,
  anyDuplicated(model_data$ID) == 0,
  !anyNA(model_data)
)

# Reproduce the original training and test split.
set.seed(260)

train_index <- sample(
  seq_len(nrow(model_data)),
  size = floor(0.8 * nrow(model_data))
)

train <- model_data[train_index, ]
test <- model_data[-train_index, ]

# Verify sample sizes and participant separation.
stopifnot(
  nrow(train) == 3364,
  nrow(test) == 842,
  length(intersect(train$ID, test$ID)) == 0
)

# Define the binary classification outcome.
train$obesity_class <- factor(
  train$obesity,
  levels = c(0, 1),
  labels = c("No", "Yes")
)

# Reproduce the same five cross-validation folds.
set.seed(260)

folds <- sample(
  rep(1:5, length.out = nrow(train))
)

# Define candidate values for mtry.
rf_grid <- data.frame(
  mtry = 1:4
)

# Perform five-fold cross-validation.
rf_cv_auc <- numeric(nrow(rf_grid))

for (i in seq_len(nrow(rf_grid))) {

  fold_auc <- numeric(5)

  for (k in 1:5) {

    cv_train <- train[folds != k, ]
    cv_valid <- train[folds == k, ]

    rf_fit <- randomForest(
      obesity_class ~ Poverty + Age + Sex + Race1,
      data = cv_train,
      ntree = 500,
      mtry = rf_grid$mtry[i]
    )

    rf_prob <- predict(
      rf_fit,
      newdata = cv_valid,
      type = "prob"
    )[, "Yes"]

    cv_roc <- roc(
      response = cv_valid$obesity,
      predictor = rf_prob,
      levels = c(0, 1),
      direction = "<",
      quiet = TRUE
    )

    fold_auc[k] <- as.numeric(auc(cv_roc))
  }

  rf_cv_auc[i] <- mean(fold_auc)

  cat("\nCompleted mtry =", rf_grid$mtry[i], "\n")
}

# Select the best mtry value.
rf_grid$mean_cv_auc <- rf_cv_auc

best_mtry <- rf_grid$mtry[
  which.max(rf_grid$mean_cv_auc)
]

cat("\nRandom Forest cross-validation results:\n")
print(rf_grid)

cat("\nBest mtry:", best_mtry, "\n")

# Fit the final Random Forest model.
set.seed(260)

rf_model <- randomForest(
  obesity_class ~ Poverty + Age + Sex + Race1,
  data = train,
  ntree = 500,
  mtry = best_mtry
)

# Predict obesity probabilities on the test set.
rf_prob <- predict(
  rf_model,
  newdata = test,
  type = "prob"
)[, "Yes"]

# Evaluate test ROC AUC.
roc_rf <- roc(
  response = test$obesity,
  predictor = rf_prob,
  levels = c(0, 1),
  direction = "<",
  quiet = TRUE
)

auc_rf <- as.numeric(auc(roc_rf))

cat("\nRandom Forest test AUC:", auc_rf, "\n")

# Load the original model comparison.
previous_results <- read.csv(
  "inst/results/nhanes_model_comparison.csv"
)

# Combine all three models.
all_models <- rbind(
  previous_results,
  data.frame(
    Model = "Random Forest",
    Test_AUC = auc_rf,
    Training_N = nrow(train),
    Test_N = nrow(test)
  )
)

cat("\nFinal comparison of all three models:\n")
print(all_models)

# Save Random Forest cross-validation results.
write.csv(
  rf_grid,
  "inst/results/nhanes_rf_cv.csv",
  row.names = FALSE
)

# Save the three-model comparison.
write.csv(
  all_models,
  "inst/results/nhanes_all_models.csv",
  row.names = FALSE
)

# Load previously calculated ROC coordinates.
previous_roc <- read.csv(
  "inst/results/nhanes_roc.csv"
)

# Add Random Forest ROC coordinates.
all_roc <- rbind(
  previous_roc,
  data.frame(
    FPR = 1 - roc_rf$specificities,
    TPR = roc_rf$sensitivities,
    Model = "Random Forest"
  )
)

write.csv(
  all_roc,
  "inst/results/nhanes_all_roc.csv",
  row.names = FALSE
)