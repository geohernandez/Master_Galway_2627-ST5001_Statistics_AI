# =====================================================================
# SECTION 4 - SUBSET SELECTION (all 7 methods)      Student ID: 26293856
# Needs: install.packages(c("leaps", "glmnet")) once, then library() below
# Run AFTER the data import (clothing already cleaned: n = 56)
# Candidate predictors: Recency, Freq12, Dollar12, Freq24, Dollar24, Card
# =====================================================================
library(tidyverse)
library(leaps)    # regsubsets(): best subset
library(glmnet)   # cv.glmnet(): lasso

# ---- 4.0 Candidate variables: the six original explanatory variables -----------------
p <- ncol(clothing) - 1                        # number of candidate predictors (6)
vars <- setdiff(names(clothing), "Amount")     # their names

# ---- 4.1 METHOD 1: Best subset (best model of each size) -----------------------------
rs <- regsubsets(Amount ~ ., data = clothing, nvmax = p, method = "exhaustive")
ss <- summary(rs)
best_by_size <- tibble(
  size  = 1:p,
  adjR2 = ss$adjr2, BIC = ss$bic, Cp = ss$cp,
  vars  = apply(ss$which[, -1], 1, function(w) paste(names(w)[w], collapse = " + ")))
best_by_size                                   # look at the table
which.max(ss$adjr2); which.min(ss$bic); which.min(ss$cp)   # best size by each criterion

# ---- 4.2 METHOD 2: All possible subsets (fit every one of the 2^p - 1 models) --------
combos <- unlist(lapply(1:p, function(k) combn(vars, k, simplify = FALSE)), recursive = FALSE)
sigma2_full <- summary(lm(Amount ~ ., data = clothing))$sigma^2    # for Mallows Cp
all_models <- map_dfr(combos, function(v) {
  m <- lm(reformulate(v, "Amount"), data = clothing)
  tibble(vars = paste(v, collapse = " + "), k = length(v),
         adjR2 = summary(m)$adj.r.squared, AIC = AIC(m), BIC = BIC(m),
         Cp = sum(resid(m)^2) / sigma2_full - nrow(clothing) + 2 * (length(v) + 1))
})
nrow(all_models)                               # 63 models
all_models %>% arrange(BIC) %>% head(5)        # best by BIC
all_models %>% arrange(AIC) %>% head(3)        # best by AIC

# ---- 4.3 METHODS 3-6: the four stepwise procedures (criterion = AIC) -----------------
full <- lm(Amount ~ ., data = clothing)        # model with everything
null <- lm(Amount ~ 1, data = clothing)        # intercept only
scope <- list(lower = formula(null), upper = formula(full))
backward <- step(full, direction = "backward", trace = 0)                    # 3
forward  <- step(null, scope = scope, direction = "forward", trace = 0)      # 4
both_full  <- step(full, scope = scope, direction = "both", trace = 0)       # 5
both_empty <- step(null, scope = scope, direction = "both", trace = 0)       # 6
sel <- function(m) paste(attr(terms(m), "term.labels"), collapse = " + ")
sapply(list(Backward = backward, Forward = forward, Both_from_full = both_full,
            Both_from_empty = both_empty), sel)
# To SEE the steps, rerun one with trace = 1, e.g. step(full, direction = "backward")

# ---- 4.4 METHOD 7: Lasso, lambda chosen by 10-fold cross-validation ------------------
X <- model.matrix(Amount ~ ., data = clothing)[, -1]   # predictors as a matrix
y <- clothing$Amount
set.seed("26293856")                                   # same seed as the brief asks
cv <- cv.glmnet(X, y, alpha = 1, nfolds = 10)          # alpha = 1 means lasso
c(lambda_min = cv$lambda.min, lambda_1se = cv$lambda.1se)
coef(cv, s = "lambda.min")                             # coefficients at the best lambda
coef(cv, s = "lambda.1se")                             # simpler model, 1 SE rule
plot(cv)                                               # CV error against log(lambda)

# ---- 4.5 TABLE 5: put it all together ------------------------------------------------
lasso_vars <- function(s) { b <- coef(cv, s = s); rownames(b)[as.vector(b) != 0][-1] }
table5 <- tibble(
  Method = c("Best subset", "All possible regressions", "Backward elimination",
             "Forward selection", "Stepwise, from full model", "Stepwise, from empty model",
             "Lasso (lambda.min)", "Lasso (lambda.1se)"),
  Variables = c(best_by_size$vars[which.min(ss$bic)],
                all_models$vars[which.min(all_models$BIC)],
                sel(backward), sel(forward), sel(both_full), sel(both_empty),
                paste(lasso_vars("lambda.min"), collapse = " + "),
                paste(lasso_vars("lambda.1se"), collapse = " + ")),
  Criterion = c("min BIC", "min BIC", "AIC", "AIC", "AIC", "AIC",
                sprintf("CV, lambda = %.2f", cv$lambda.min), sprintf("CV 1-SE, lambda = %.2f", cv$lambda.1se)))
table5
write.csv(table5, "output/table5_subset_selection.csv", row.names = FALSE)

# ---- 4.6 FIGURE 3: criteria by model size --------------------------------------------
df <- best_by_size %>% select(size, `Adjusted R2` = adjR2, BIC, `Mallows Cp` = Cp) %>%
  pivot_longer(-size)
winner <- df %>% group_by(name) %>%
  filter(if (first(name) == "Adjusted R2") value == max(value) else value == min(value))
fig3 <- ggplot(df, aes(size, value)) + geom_line() + geom_point() +
  geom_point(data = winner, shape = 21, size = 5, colour = "red", stroke = 1.2) +
  facet_wrap(~name, scales = "free_y") + scale_x_continuous(breaks = 1:p) + theme_bw() +
  labs(x = "Number of predictors in the best model of each size", y = NULL,
       title = "Best-subset criteria by model size (red ring = best)")
fig3
ggsave("output/subsets_criterion.png", fig3, width = 9, height = 3.4, dpi = 300)

# ---- 4.7 Compare the shortlisted models side by side ---------------------------------
final2 <- lm(Amount ~ Freq12 + Dollar12, data = clothing)             # BIC / Cp / stepwise choice
final3 <- lm(Amount ~ Recency + Freq12 + Dollar12, data = clothing)   # next best (adj R2 order)
final6 <- lm(Amount ~ ., data = clothing)                              # maximal model
anova(final2, final3)                          # is Recency worth adding? (partial F-test)
loocv <- function(m) sqrt(mean((resid(m) / (1 - hatvalues(m)))^2))   # leave-one-out RMSE
tibble(model = c("Freq12 + Dollar12", "+ Recency", "all six"),
       adjR2 = c(summary(final2)$adj.r.squared, summary(final3)$adj.r.squared, summary(final6)$adj.r.squared),
       RSE = c(summary(final2)$sigma, summary(final3)$sigma, summary(final6)$sigma),
       BIC = c(BIC(final2), BIC(final3), BIC(final6)),
       LOOCV_RMSE = c(loocv(final2), loocv(final3), loocv(final6)))
