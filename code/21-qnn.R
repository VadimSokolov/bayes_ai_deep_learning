# Code of chapter: Quantile Neural Networks
# Every R chunk of the chapter in book order, including the ones the book does not print. Chunks the book does not run are commented out.
# Run from the book folder: Rscript code/21-qnn.R. Data are read from the data folder. Figures go to the graphics device (Rplots.pdf under Rscript).
# Packages: dplyr, ggplot2, knitr, quantreg, tidyr

source("code/common.R")

# ---- Linear Quantile Regression --------------------------------------------

# Define the check loss (pinball loss) function
check_loss <- function(u, tau) {
    # rho_tau(u) = u * (tau - I(u < 0))
    u * (tau - (u < 0))
}

# Objective function: sum of check losses for quantile regression
quantile_objective <- function(beta, X, y, tau) {
    y_pred <- X %*% beta
    residuals <- y - y_pred
    sum(check_loss(residuals, tau))
}

# Prepare data
X <- cbind(1, log(mtcars$disp)) # Design matrix with intercept
y <- log(mtcars$mpg)

# [fig-plot-mtcars]
# Fit quantile regression models using optim()
quantiles <- c(0.1, 0.5, 0.9)
results <- list()

for (tau in quantiles) {
    # Initial values (use OLS estimates as starting point)
    ols_fit <- lm(log(mpg) ~ log(disp), data = mtcars)
    beta_init <- coef(ols_fit)

    # Optimize using BFGS (quasi-Newton method)
    # The check loss is non-differentiable at zero, so BFGS, which assumes a
    # smooth objective, only approximates the minimum
    optim_result <- optim(
        par = beta_init,
        fn = quantile_objective,
        X = X,
        y = y,
        tau = tau,
        method = "BFGS"
    )

    results[[as.character(tau)]] <- list(
        coefficients = optim_result$par,
        value = optim_result$value,
        convergence = optim_result$convergence
    )
}

# Also fit OLS for comparison
ols_model <- lm(log(mpg) ~ log(disp), data = mtcars)

# Create visualization
plot(log(mtcars$disp), log(mtcars$mpg),
    pch = 16, col = "grey50",
    xlab = "log(Displacement)",
    ylab = "log(Miles per Gallon)"
)

# Add regression lines
disp_range <- seq(min(log(mtcars$disp)), max(log(mtcars$disp)), length.out = 100)

# OLS line
abline(ols_model, col = 1, lwd = 2, lty = 2)

# Quantile regression lines
colors <- c(4, 2, 4)
for (i in seq_along(quantiles)) {
    tau <- quantiles[i]
    beta <- results[[as.character(tau)]]$coefficients
    # Predicted values: y = beta_0 + beta_1 * x
    pred <- beta[1] + beta[2] * disp_range
    lines(disp_range, pred, col = colors[i], lwd = 2, lty = c(3, 1, 4)[i])
}

# Add legend
legend("topright",
    legend = c(
        "OLS (Mean)",
        expression(tau == 0.1),
        expression(tau == 0.5 ~ "(Median)"),
        expression(tau == 0.9)
    ),
    col = c(1, colors), lty = c(2, 3, 1, 4), lwd = 2
)

# [tbl-quantile-regression-results]
results_table <- data.frame(
    Model = c(sprintf("$\\tau = %.1f$ (quantile)", quantiles), "OLS (mean)"),
    Intercept = sprintf("$%.4f$", c(sapply(results, function(r) r$coefficients[1]), coef(ols_model)[1])),
    Slope = sprintf("$%.4f$", c(sapply(results, function(r) r$coefficients[2]), coef(ols_model)[2]))
)
knitr::kable(results_table, row.names = FALSE, align = c("l", "r", "r"))

# ---- An Instructional Linear Baseline --------------------------------------

# [fig-demand-forecast]
# Load required libraries
library(quantreg) # For quantile regression
library(ggplot2)
library(dplyr)
library(tidyr)

# Set seed for reproducibility
set.seed(42)

# Generate synthetic demand data for multiple products
generate_demand_data <- function(n_days = 365 * 2, n_products = 5) {
    days <- 1:n_days

    # Create data frame
    data_list <- lapply(1:n_products, function(p) {
        # Base parameters varying by product
        base_demand <- 50 + p * 20
        trend <- 0.05 * p

        # Seasonal components
        weekly_pattern <- 10 * sin(2 * pi * days / 7 + p)
        monthly_pattern <- 15 * sin(2 * pi * days / 30.5 + p * 0.5)

        # Promotional effect (random promotions)
        promo <- rbinom(n_days, 1, 0.1) # 10% of days have promotions
        promo_effect <- promo * (30 + 20 * p)

        # Trend + seasonality + promotions + noise
        mu <- base_demand + trend * days + weekly_pattern + monthly_pattern + promo_effect

        # Heteroskedastic noise (variance increases with demand)
        sigma <- 5 + 0.1 * mu
        demand <- pmax(0, rnorm(n_days, mu, sigma)) # Demand can't be negative

        data.frame(
            product = paste0("Product_", p),
            day = days,
            demand = demand,
            promo = promo,
            day_of_week = (days %% 7) + 1,
            day_of_month = ((days - 1) %% 30) + 1
        )
    })

    do.call(rbind, data_list)
}

# Generate data
demand_data <- generate_demand_data(n_days = 365 * 2, n_products = 3)

# Create lagged features
demand_data <- demand_data %>%
    group_by(product) %>%
    arrange(day) %>%
    mutate(
        lag_1 = lag(demand, 1, default = NA),
        lag_7 = lag(demand, 7, default = NA),
        lag_30 = lag(demand, 30, default = NA)
    ) %>%
    ungroup() %>%
    filter(!is.na(lag_30)) # Remove rows with NA lags

# Train/test split
train_days <- max(demand_data$day) - 90
train_data <- demand_data %>% filter(day <= train_days)
test_data <- demand_data %>% filter(day > train_days)

# Quantile regression for multiple quantiles
quantiles <- c(0.1, 0.3, 0.5, 0.7, 0.9)
models <- list()

for (q in quantiles) {
    models[[as.character(q)]] <- rq(
        demand ~ product + day + promo + day_of_week + day_of_month +
            lag_1 + lag_7 + lag_30,
        tau = q,
        data = train_data
    )
}

# Generate predictions for test set
predictions <- test_data
for (q in quantiles) {
    col_name <- paste0("q_", gsub("\\.", "", sprintf("%.2f", q)))
    predictions[[col_name]] <- predict(models[[as.character(q)]], newdata = test_data)
}

# Calculate prediction intervals and coverage
predictions <- predictions %>%
    mutate(
        in_80_interval = (demand >= q_010 & demand <= q_090),
        in_40_interval = (demand >= q_030 & demand <= q_070)
    )

# Calculate metrics
coverage_80 <- mean(predictions$in_80_interval, na.rm = TRUE)
coverage_40 <- mean(predictions$in_40_interval, na.rm = TRUE)
mae_median <- mean(abs(predictions$demand - predictions$q_050), na.rm = TRUE)

# Visualization
par(mfrow = c(2, 1))

# Plot 1: Training data for one product
product_1_train <- train_data %>% filter(product == "Product_1")
rng <- range(product_1_train$demand)
plot(product_1_train$day, product_1_train$demand,
    type = "l", col = 1,
    xlab = "Day", ylab = "Demand",
    ylim = c(rng[1], rng[2] + 0.18 * diff(rng))
)
points(product_1_train$day[product_1_train$promo == 1],
    product_1_train$demand[product_1_train$promo == 1] + 0.05 * diff(rng),
    col = 2, pch = 2, cex = 0.7
)
legend("topleft",
    legend = c("Demand", "Promotion"),
    col = c(1, 2), lwd = c(1, NA), pch = c(NA, 2), horiz = TRUE
)

# Plot 2: Forecasts with quantiles (fan chart)
product_1_test <- predictions %>% filter(product == "Product_1")
rng <- range(product_1_test$q_010, product_1_test$q_090, product_1_test$demand)
plot(product_1_test$day, product_1_test$demand,
    type = "n", xlab = "Day", ylab = "Demand",
    ylim = c(rng[1] - 0.06 * diff(rng), rng[2] + 0.22 * diff(rng))
)
grid(nx = NA, ny = NULL)

# Add prediction intervals
polygon(c(product_1_test$day, rev(product_1_test$day)),
    c(product_1_test$q_010, rev(product_1_test$q_090)),
    col = "grey88", border = NA
)
polygon(c(product_1_test$day, rev(product_1_test$day)),
    c(product_1_test$q_030, rev(product_1_test$q_070)),
    col = "grey74", border = NA
)

# Add quantile lines and actual demand
lines(product_1_test$day, product_1_test$demand, col = 1, lwd = 1.2)
lines(product_1_test$day, product_1_test$q_050, col = 2, lty = 2, lwd = 2)

# Mark promotion days
promo_days <- product_1_test$day[product_1_test$promo == 1]
points(promo_days, rep(rng[1] - 0.05 * diff(rng), length(promo_days)), col = 2, pch = 2, cex = 0.7)

legend("topleft",
    legend = c("Actual", "P50 (median)", "P10-P90 (80%)", "P30-P70 (40%)"),
    col = c("black", book_colors[2], "grey88", "grey74"),
    lwd = c(1.2, 2, 6, 6), lty = c(1, 2, 1, 1), horiz = TRUE
)
par(mfrow = c(1, 1))

# ---- Optional Comparison: Quantile Trend Filtering -------------------------

# [fig-trend-filtering-quantile]
# Set seed for reproducibility
set.seed(123)

# Generate nonlinear synthetic data with heteroskedasticity
n <- 100
x <- sort(runif(n, 0, 10))

# True function with different regimes
f_true <- ifelse(x < 3, 1 + 0.5 * x,
    ifelse(x < 5, 2.5 + 2 * (x - 3),
        6.5 + 0.2 * (x - 5)
    )
)

# Heteroskedastic noise that increases with x
sigma <- 0.3 + 0.1 * x
y <- f_true + rnorm(n, 0, sigma)

# Define second-order difference operator
D2 <- function(n) {
    D <- matrix(0, n - 2, n)
    for (i in 1:(n - 2)) {
        D[i, i:(i + 2)] <- c(1, -2, 1)
    }
    return(D)
}

# Exact trend filtering fit as a quantile regression linear program
library(quantreg)
trend_filter <- function(y, lambda, tau, D) {
    n <- length(y)
    as.numeric(rq.fit(rbind(diag(n), lambda * D, -lambda * D),
        c(y, rep(0, 2 * (n - 2))), tau = tau)$coefficients)
}

quantiles <- c(0.1, 0.5, 0.9)
lambda <- 2.0 # Smoothing parameter
D <- D2(n)

results_tf <- list()
for (tau in quantiles) {
    results_tf[[as.character(tau)]] <- trend_filter(y, lambda, tau, D)
}

# Visualization
par(mfrow = c(1, 2))

# Left panel: Data and trend filtering estimates
plot(x, y,
    pch = 16, col = "grey65", cex = 0.6,
    xlab = "x", ylab = "y", ylim = range(c(y, unlist(results_tf)))
)

# True function
lines(x, f_true, col = 1, lwd = 2, lty = 2)

# Quantile estimates
colors <- c(4, 2, 4)
for (i in seq_along(quantiles)) {
    tau <- quantiles[i]
    lines(x, results_tf[[as.character(tau)]],
        col = colors[i], lwd = 2, lty = c(3, 1, 4)[i]
    )
}

legend("bottomright",
    legend = expression("True mean", tau == 0.1, tau == 0.5, tau == 0.9),
    col = c(1, colors),
    lty = c(2, 3, 1, 4),
    lwd = 2
)

# Right panel: Uncertainty quantification
plot(x, y,
    pch = 16, col = "grey65", cex = 0.6,
    xlab = "x", ylab = "y", ylim = range(c(y, unlist(results_tf)))
)

# Fill prediction intervals
polygon(c(x, rev(x)),
    c(results_tf[["0.1"]], rev(results_tf[["0.9"]])),
    col = adjustcolor("grey70", 0.4), border = NA
)

# Quantile curves
lines(x, results_tf[["0.1"]], col = 4, lwd = 2, lty = 3)
lines(x, results_tf[["0.5"]], col = 2, lwd = 2)
lines(x, results_tf[["0.9"]], col = 4, lwd = 2, lty = 4)

legend("topleft",
    legend = c("P50 (median)", "P10-P90 (80%)"),
    col = c(book_colors[2], "grey80"),
    lwd = c(2, 6)
)
par(mfrow = c(1, 1))
