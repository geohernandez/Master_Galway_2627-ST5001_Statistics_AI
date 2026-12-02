# =====================================================================
# ST5001 Assignment 5 - Clothing retailer: predicting Amount spent
# Script 1 of the analysis: SETUP, DATA, EXPLORATION, MAXIMAL MODEL
# =====================================================================

# ---- 0. Packages ----------------------------------------------------
# install.packages(c("tidyverse", "car", "leaps", "glmnet", "GGally"))  # once, if missing
library(tidyverse)   # data wrangling (filter, %>%) and ggplot2 graphs
library(car)         # vif(): variance inflation factors

dir.create("output", showWarnings = FALSE)   # folder for figures/tables you will paste into Word

# ---- 1. Read and clean the data (code given in the brief) ----------
clothing <- read.csv("clothing.csv")
nrow(clothing)                                # 60 customers in the raw file

# Remove 3 returns (Amount = 0) and 1 data-entry error (Amount = 1,506,000)
clothing <- clothing %>% filter(!Amount %in% c(0, 1506000))
nrow(clothing)                                # must be 56

# Q3 uses "the first person in the dataset" = first row AFTER cleaning.
# It should match the brief: Amount 30, Recency 6, Freq12 3, Dollar12 140, Freq24 4, Dollar24 225, Card 0
clothing[1, ]

# ---- 2. Explore: what does each variable look like? ----------------
summary(clothing)                             # ranges, means, medians
# Amount is the response; the other 6 are explanatory variables.

# 2a. Distribution of the response (is it skewed? any extreme values?)
hist(clothing$Amount, breaks = 20, main = "Amount spent", xlab = "Amount ($)")

# 2b. Relationships: correlation matrix (r between every pair of variables)
round(cor(clothing), 2)
# Read the Amount column: which predictors relate to the response?
# Read the rest: which PREDICTORS relate to each other (|r| > 0.7 = warning of multicollinearity)?

# 2c. Matrix plot (required by the brief): every pair of variables at once
png("output/matrix_plot.png", width = 1400, height = 1400, res = 150)
pairs(clothing, panel = panel.smooth, pch = 16, cex = 0.6,
      main = "Clothing data: matrix plot")
dev.off()
pairs(clothing, panel = panel.smooth, pch = 16, cex = 0.6)   # show it on screen too
# Optional nicer version: GGally::ggpairs(clothing)

# ---- 3. Maximal model: ALL features, no selection yet ---------------
full <- lm(Amount ~ ., data = clothing)       # "." = all other columns
summary(full)                                 # coefficients, t-tests, R-squared, adj R-squared, F-test
confint(full)                                 # 95% confidence intervals

# 3a. Multicollinearity check
vif(full)                                     # > 5 (or 10) = predictor overlaps with the others

# 3b. Overfitting signs: R-squared far above adjusted R-squared? F significant but few t significant?

# ---- NEXT SESSIONS (TODO) -------------------------------------------
# 4. Quadratic terms / new variables (hint in the brief)
# 5. Best subset + all possible subsets (leaps::regsubsets)
# 6. Four stepwise methods (step(): backward, forward, both from full, both from empty)
# 7. Lasso (glmnet)
# 8. Compare all methods -> choose the final model
# 9. Final model: interpretation, diagnostics (plot(model))
# 10. Bootstrap, 10,000 resamples, set.seed(<your student id>)
# 11. Prediction + 95% interval for the first customer
