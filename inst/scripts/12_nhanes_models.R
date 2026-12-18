library(e1071)
library(pROC)

# Reproduce the analytical cohort.
source("inst/scripts/11_nhanes_cohort.R")

# Select predictors and outcome.
model_data <- analysis_data %>%
  select(ID, Poverty, Age, Sex, Race1, obesity)

# Verify the analytical sample.
stopifnot(
  nrow(model_data) == 4206,
  anyDuplicated(model_data$ID) == 0,
  !anyNA(model_data)
)

# Set a reproducible random seed.
set.seed(260)

# Create training and test sets.
train_index <- sample(
  seq_len(nrow(model_data)),
  size = floor(0.8 * nrow(model_data))
)

train <- model_data[train_index, ]
test <- model_data[-train_index, ]

# Verify that no participant appears in both sets.
stopifnot(
  length(intersect(train$ID, test$ID)) == 0
)

cat("\nTraining sample:", nrow(train), "\n")
cat("Test sample:", nrow(test), "\n")

cat("\nTraining obesity prevalence:\n")
print(mean(train$obesity))

cat("\nTest obesity prevalence:\n")
print(mean(test$obesity))

# Model 1: Logistic regression.
logistic_model <- glm(
  obesity ~ Poverty + Age + Sex + Race1,
  data = train,
  family = binomial()
)

# Predict probabilities for the test set.
logistic_prob <- predict(
  logistic_model,
  newdata = test,
  type = "response"
)

# Calculate test ROC and AUC.
roc_logistic <- roc(
  response = test$obesity,
  predictor = logistic_prob,
  levels = c(0, 1),
  direction = "<",
  quiet = TRUE
)

auc_logistic <- as.numeric(auc(roc_logistic))

# Model 2: Radial basis function SVM.
train$obesity_class <- factor(
  train$obesity,
  levels = c(0, 1),
  labels = c("No", "Yes")
)

# Define candidate hyperparameters.
parameter_grid <- expand.grid(
  cost = c(0.1, 1, 10),
  gamma = c(0.01, 0.1, 1)
)

# Assign training observations to five folds.
set.seed(260)

folds <- sample(
  rep(1:5, length.out = nrow(train))
)

# Perform five-fold cross-validation.
cv_auc <- numeric(nrow(parameter_grid))

for (i in seq_len(nrow(parameter_grid))) {

  fold_auc <- numeric(5)

  for (k in 1:5) {

    cv_train <- train[folds != k, ]
    cv_valid <- train[folds == k, ]

    svm_fit <- svm(
      obesity_class ~ Poverty + Age + Sex + Race1,
      data = cv_train,
      kernel = "radial",
      cost = parameter_grid$cost[i],
      gamma = parameter_grid$gamma[i],
      scale = TRUE
    )

    cv_pred <- predict(
      svm_fit,
      newdata = cv_valid,
      decision.values = TRUE
    )

    decision <- attr(
      cv_pred,
      "decision.values"
    )

    # Orient the scores toward the obesity class.
    if (colnames(decision)[1] == "No/Yes") {
      decision <- -decision
    }

    cv_roc <- roc(
      response = cv_valid$obesity,
      predictor = as.numeric(decision),
      levels = c(0, 1),
      direction = "<",
      quiet = TRUE
    )

    fold_auc[k] <- as.numeric(auc(cv_roc))
  }

  cv_auc[i] <- mean(fold_auc)

  cat("\nCompleted parameter combination", i, "\n")
}

# Identify the best hyperparameters.
parameter_grid$mean_cv_auc <- cv_auc

best_parameters <- parameter_grid[
  which.max(parameter_grid$mean_cv_auc),
]

cat("\nCross-validation results:\n")
print(parameter_grid)

cat("\nBest SVM parameters:\n")
print(best_parameters)

# Fit the final SVM using all training observations.
svm_model <- svm(
  obesity_class ~ Poverty + Age + Sex + Race1,
  data = train,
  kernel = "radial",
  cost = best_parameters$cost,
  gamma = best_parameters$gamma,
  scale = TRUE
)

# Generate decision scores for the test set.
svm_pred <- predict(
  svm_model,
  newdata = test,
  decision.values = TRUE
)

svm_score <- attr(
  svm_pred,
  "decision.values"
)

if (colnames(svm_score)[1] == "No/Yes") {
  svm_score <- -svm_score
}

# Calculate SVM test ROC and AUC.
roc_svm <- roc(
  response = test$obesity,
  predictor = as.numeric(svm_score),
  levels = c(0, 1),
  direction = "<",
  quiet = TRUE
)

auc_svm <- as.numeric(auc(roc_svm))

# Compare held-out model performance.
model_comparison <- data.frame(
  Model = c(
    "Logistic Regression",
    "RBF SVM"
  ),
  Test_AUC = c(
    auc_logistic,
    auc_svm
  ),
  Training_N = nrow(train),
  Test_N = nrow(test)
)

cat("\nFinal model comparison:\n")
print(model_comparison)

# Save cross-validation and model results.
write.csv(
  parameter_grid,
  "inst/results/nhanes_cv_results.csv",
  row.names = FALSE
)

write.csv(
  model_comparison,
  "inst/results/nhanes_model_comparison.csv",
  row.names = FALSE
)

# Save ROC coordinates for visualization.
roc_data <- rbind(
  data.frame(
    FPR = 1 - roc_logistic$specificities,
    TPR = roc_logistic$sensitivities,
    Model = "Logistic Regression"
  ),

  data.frame(
    FPR = 1 - roc_svm$specificities,
    TPR = roc_svm$sensitivities,
    Model = "RBF SVM"
  )
)

write.csv(
  roc_data,
  "inst/results/nhanes_roc.csv",
  row.names = FALSE
)