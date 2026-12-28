# Code of chapter: Forecasting
# Every R chunk of the chapter in book order, including the ones the book does not print. Chunks the book does not run are commented out.
# Run from the book folder: Rscript code/15-forecasting.R. Data are read from the data folder. Figures go to the graphics device (Rplots.pdf under Rscript).
# Data: data/AAPL.csv, data/GSPC.csv, data/timeseries/model12-sp500.RData, data/timeseries/model123.RData, data/timeseries/rec_data_20160613.csv, data/timeseries/tsmodel-nber.RData
# Packages: bsts, fma, fpp2, ggplot2, gridExtra, scales, xts

source("code/common.R")

# ---- Structural Time Series Models -----------------------------------------

# [fig-randomwalk]
library(xts)
AAPL <- read.csv("data/AAPL.csv")
AAPL <- xts(AAPL, order.by = as.Date(rownames(AAPL), "%Y-%m-%d"))
set.seed(17) # Kharlamov
p <- as.numeric(AAPL$AAPL.Adjusted)
mu <- mean(diff(p), na.rm = T)
s <- 0.1 * sd(diff(p), na.rm = T)
n <- length(p)
rw <- rep(p[1], n)
for (i in 2:n) {
  rw[i] <- max(min(p), rw[i - 1] + rnorm(1, mu, s))
}
plot(p, xlab = "Trading day", ylab = "AAPL Price", type = "l", lwd = 2, col = 4)
plot(rw, type = "l", xlab = "Trading day", ylab = "AAPL Price", lwd = 2, col = 2)

# ---- Nowcasting ------------------------------------------------------------

# [fig-bsts]
library(bsts) # load the bsts package
data(iclaims) # bring the initial.claims data into scope
plot(initial.claims$iclaimsNSA, lwd = 2, xlab = "Year", ylab = "Initial claims (standardized)", col = 4)

# (the book does not run this chunk when it builds; it has no output in the book, and it is commented out here: remove the comment marks to run it)
# ss <- AddLocalLinearTrend(list(), initial.claims$iclaimsNSA)
# ss <- AddSeasonal(ss, initial.claims$iclaimsNSA, nseasons = 52)
# model1 <- bsts(initial.claims$iclaimsNSA, state.specification = ss, niter = 1000)

load("data/timeseries/model123.RData")

# [fig-claims]
model1$state.specification[[1]]$name <- dimnames(model1$state.contributions)[[2]][1] <- "Trend"
model1$state.specification[[2]]$name <- dimnames(model1$state.contributions)[[2]][2] <- "Seasonal"
plot(model1, ylab = "Claims (standardized)", xlab = "Year", show.actuals = FALSE,
  burn = 200)
points(model1$timestamp.info$timestamps, model1$original.series, pch = 1,
  cex = 0.25, col = "grey50")
par(mar = c(2.5, 2.5, 1.5, 0.5), cex.axis = 0.6, cex.lab = 0.7, cex.main = 0.7)
plot(model1, "components", ylab = "Contribution", xlab = "Year", burn = 200)

# [fig-predict1]
pred1 <- predict(model1, horizon = 12, burn = 200)
plot(pred1, plot.original = 104, ylab = "Claims (standardized)", xlab = "Year",
  median.color = 1, interval.color = "grey30")

# ---- Regression with Spike and Slab Priors ---------------------------------

# (the book does not run this chunk when it builds; it has no output in the book, and it is commented out here: remove the comment marks to run it)
# # Fit a bsts model with expected model size 1, the default.
# model2 <- bsts(iclaimsNSA ~ ., state.specification = ss, niter = 1000,
#   data = initial.claims)
# # Fit a bsts model with expected model size 5, to include more coefficients.
# # expected.model.size is passed to SpikeSlabPrior.
# model3 <- bsts(iclaimsNSA ~ ., state.specification = ss, niter = 1000,
#   data = initial.claims, expected.model.size = 5)

# [fig-plotmodel2]
par(mar = c(2.5, 2.5, 1.5, 0.5), cex.axis = 0.9, cex.lab = 1.05, cex.main = 1.05)
model2$state.specification[[1]]$name <- dimnames(model2$state.contributions)[[2]][1] <- "Trend"
model2$state.specification[[2]]$name <- dimnames(model2$state.contributions)[[2]][2] <- "Seasonal"
plot(model2, "comp", ylab = "Contribution", xlab = "Year")

# [fig-model23]
op <- par(ps = 4, cex.axis = 1.5, cex.lab = 2.1, mar = c(2.5, 0, 0.3, 0.5)) # bsts sets the left margin from the width of the names at this font size
plot(model2, "coef")
plot(model3, "coef")
par(op)

# [fig-bstshist]
# unemployment.office
hist(model3$coefficients[-(1:SuggestBurn(0.1, model3)), 10], breaks = 25, main = "", xlab = expression(beta * ", unemployment office"), col = "lightblue")
# idaho.unemployment
hist(model3$coefficients[-(1:SuggestBurn(0.1, model3)), 3], breaks = 25, main = "", xlab = expression(beta * ", Idaho unemployment"), col = "lightblue")
hist(model2$coefficients[-(1:SuggestBurn(0.1, model2)), 3], breaks = 25, main = "", xlab = expression(beta * ", Idaho unemployment"), col = "lightblue")

# ---- Model Diagnostics: Did the Google Data Help? --------------------------

# [fig-compare-models]
# bsts::CompareBstsModels with shorter axis titles, a gap between the two panels and an unboxed legend in the lower right
CompareBstsModels <- function(model.list, colors, lwd = 2, xlab = "Time") {
  burn <- SuggestBurn(0.1, model.list[[1]])
  cum <- sapply(model.list, function(m) cumsum(abs(colMeans(bsts.prediction.errors(m, burn = burn)$in.sample))))
  idx <- model.list[[1]]$timestamp.info$timestamps
  op <- par(mfrow = c(2, 1), mar = c(0.5, 2.5, 0.5, 0.5))
  plot(zoo(cum[, 1], idx), ylim = range(cum), ylab = "Cumulative abs. error", xaxt = "n", lwd = lwd, col = colors[1])
  axis(2)
  for (i in 2:ncol(cum)) lines(zoo(cum[, i], idx), lty = i, col = colors[i], lwd = lwd)
  grid(nx = NA)
  legend("bottomright", names(model.list), lty = 1:ncol(cum), col = colors, lwd = lwd, bg = "white", box.col = "white", cex = 0.7)
  par(mar = c(2.5, 2.5, 0.5, 0.5))
  plot(model.list[[1]]$original.series, main = "", ylab = "Claims (std.)", xlab = xlab)
  grid(nx = NA)
  par(op)
  invisible(cum)
}
CompareBstsModels(
  list(
    "Model 1" = model1,
    "Model 2" = model2,
    "Model 3" = model3
  ),
  colors = c(1, 2, 4)
)

# ---- Long-term Forecasting -------------------------------------------------

# [fig-sp500-levels]
GSPC <- read.csv("data/GSPC.csv")
GSPC <- xts(GSPC, order.by = as.Date(rownames(GSPC), "%Y-%m-%d"))
plot(as.Date(index(GSPC)), as.numeric(GSPC$GSPC.Adjusted), type = "l", xlab = "Year", ylab = "S&P 500 closing value")

# [spmodel]
# (the book does not run this chunk when it builds; it has no output in the book, and it is commented out here: remove the comment marks to run it)
# sp500 <- GSPC$GSPC.Adjusted
# ss1 <- AddLocalLinearTrend(list(), sp500)
# model1 <- bsts(sp500, state.specification = ss1, niter = 1000)
# ss2 <- AddSemilocalLinearTrend(list(), sp500)
# model2 <- bsts(sp500, state.specification = ss2, niter = 1000)

# [fig-sp500]
load("data/timeseries/model12-sp500.RData")
pred1 <- predict(model1, horizon = 360)
pred2 <- predict(model2, horizon = 360)
plot(pred2, plot.original = 360, ylim = range(pred1), ylab = "S&P 500 closing value", xlab = "Year", median.color = 1, interval.color = "grey40")
plot(pred1, plot.original = 360, ylim = range(pred1), ylab = "S&P 500 closing value", xlab = "Year", median.color = 1, interval.color = "grey40")

# ---- Recession Modeling Using Non-Gaussian Data ----------------------------

# [fig-recessions]
dat <- read.csv("data/timeseries/rec_data_20160613.csv")
rec <- ts(dat$nber, start = c(1973, 4), end = c(2016, 5), frequency = 12)
plot(rec, type = "s", xlab = "Year", ylab = "Recession (1 = yes)", yaxt = "n")
axis(2, at = 0:1)

# [shift-nber]
h <- 0
# predict h months ahead
y.h <- dat$nber[-(1:h)]
hh <- length(dat$nber) - h
dat.h <- dat[1:hh, -1]
# h=0 is a special case
if (h == 0) y.h <- dat$nber
if (h == 0) dat.h <- dat[, -1]

# [gdp-model]
# (the book does not run this chunk when it builds; it has no output in the book, and it is commented out here: remove the comment marks to run it)
# # Because 'y' is 0/1 and the state is on the logit scale the default prior
# # assumed by AddLocalLevel won't work here, so we need to explicitly set the
# # priors for the variance of the state innovation errors and the initial value
# # of the state at time 0.  The 'SdPrior' and 'NormalPrior' functions used to
# # define these priors are part of the Boom package.  See R help for
# # documentation.  Note the truncated support for the standard deviation of the
# # random walk increments in the local level model.
# ss <- AddLocalLevel(list(), y.h,
#   sigma.prior = SdPrior(
#     sigma.guess = .1,
#     sample.size = 1,
#     upper.limit = 1
#   ),
#   initial.state.prior = NormalPrior(0, 5)
# )
# # Tell bsts that the observation equation should be a logistic regression by
# # passing the 'family = "logit"' argument.
# ts.model <- bsts(y.h ~ ., ss, data = dat.h, niter = 20000, family = "logit",
#   expected.model.size = 10)

# [load-nber-model]
load("data/timeseries/tsmodel-nber.RData")

# [fig-nber-plot]
# plain names of the indicators in place of the column codes
nm <- c(level = "Yield curve level", slope = "Yield curve slope", curve = "Yield curve curvature", ted = "TED spread", aaa10y = "Aaa spread", baa10y = "BBB spread", sp500ret1 = "S&P 500, 1 month", sp500ret3 = "S&P 500, 3 months", twd = "Trade-weighted dollar", vix = "VIX", rpce = "Consumption", rdpi = "Disposable income", ip = "Industrial production", house = "Housing permits", emp = "Payroll employment", ic = "Initial claims", wkhr = "Weekly hours", pmi = "PMI", gz = "GZ credit spread")
plain <- function(x) ifelse(x %in% names(nm), nm[x], x)
colnames(ts.model$coefficients) <- plain(colnames(ts.model$coefficients))
colnames(ts.model$predictors) <- plain(colnames(ts.model$predictors))
op <- par(ps = 8, cex.axis = 1, cex.lab = 1, mar = c(2.5, 2.5, 0.5, 1))
plot(ts.model, "coef", number.of.variables = 8)
par(mar = c(2.5, 2.5, 0.5, 1))
month <- seq(as.Date("1973-04-01"), by = "month", length.out = length(y.h))
plot(ts.model, time = month, ylab = expression(logit(p[t])), xlab = "Year")
r <- rle(y.h == 1)
e <- cumsum(r$lengths)
for (i in which(r$values)) rect(month[e[i] - r$lengths[i] + 1], par("usr")[3], month[e[i]], par("usr")[4], col = adjustcolor("black", 0.15), border = NA)
par(op)

# [fig-nber-predictors]
incl <- colMeans(ts.model$coefficients[-(1:SuggestBurn(0.1, ts.model)), ] != 0)
incl <- sort(incl[incl > 0.1], decreasing = TRUE)
plot(ts.model, "predictors", show.legend = FALSE, ylim = c(-4.8, 16))
lines(ts.model$timestamp.info$timestamps, scale(ts.model$original.series), col = 4, lwd = 3)
legend("top", c("Recession", paste(round(incl, 2), names(incl))), lty = c(1, seq_along(incl)), lwd = c(3, rep(1, length(incl))), col = c(palette()[4], gray(1 - incl)), ncol = 3)
title(xlab = "Month")

# ---- Stationary Series -----------------------------------------------------

# [fig-whitenoise]
set.seed(97) # McDavid
yt <- rnorm(100)
plot(yt, type = "l", xlab = "Time", ylab = expression(y[t]))

# [fig-stationary]
library(fma)
library(fpp2)
library(gridExtra)
pl <- list()
pl[[1]] <- autoplot(dj, main = "(a)", xlab = "Day", ylab = "Dow Jones index")
pl[[2]] <- autoplot(diff(dj), main = "(b)", xlab = "Day", ylab = "Daily change")
pl[[3]] <- autoplot(strikes, main = "(c)", xlab = "Year", ylab = "Strikes")
pl[[4]] <- autoplot(fma::hsales, main = "(d)", xlab = "Year", ylab = "House sales")
pl[[5]] <- autoplot(eggs, main = "(e)", xlab = "Year", ylab = "Egg price")
pl[[6]] <- autoplot(pigs, main = "(f)", xlab = "Year", ylab = "Pigs slaughtered")
pl[[7]] <- autoplot(lynx, main = "(g)", xlab = "Year", ylab = "Lynx trapped")
pl[[8]] <- autoplot(beer, main = "(h)", xlab = "Year", ylab = "Beer production")
pl[[9]] <- autoplot(elec, main = "(i)", xlab = "Year", ylab = "Electricity")
pl <- lapply(pl, function(p) {
  p$layers[[1]]$aes_params$linewidth <- 0.3
  p + scale_x_continuous(breaks = scales::breaks_pretty(3))
})
gridExtra::marrangeGrob(pl, nrow = 3, ncol = 3, top = "", layout_matrix = matrix(1:9, 3, byrow = TRUE))

# ---- Kalman Filter for Robot Localization ----------------------------------

# [fig-kf-prior]
xhat <- c(0.2, -0.2)
Sigma <- matrix(c(
  0.4, 0.3,
  0.3, 0.45
), ncol = 2)
x1 <- seq(-2, 4, length = 151)
x2 <- seq(-4, 2, length = 151)
f <- function(x1, x2, mean = xhat, varcov = Sigma) {
  # density of the bivariate normal N(mean, varcov)
  d <- cbind(x1 - mean[1], x2 - mean[2])
  exp(-rowSums(d %*% solve(varcov) * d) / 2) / (2 * pi * sqrt(det(varcov)))
}
z <- outer(x1, x2, f)
contour(x1, x2, z, xlab = expression("x"[1]), ylab = expression("x"[2]), asp = 1, drawlabels = FALSE)
points(0.2, -0.2, pch = 19)
text(-0.65, 0.65, labels = expression(hat(x)), cex = 0.8)

# [fig-kf-measure]
R <- 0.5 * Sigma
z2 <- outer(x1, x2, f, mean = c(2.4, -1.9), varcov = R)
contour(x1, x2, z2, xlab = expression("x"[1]), ylab = expression("x"[2]), asp = 1, drawlabels = FALSE, lty = 2)
points(2.4, -1.9, pch = 19)
text(3.1, -2.6, labels = "y", cex = 0.8)
contour(x1, x2, z, add = TRUE, drawlabels = FALSE, col = "grey50")
points(0.2, -0.2, pch = 19)
text(-0.65, 0.65, labels = expression(hat(x)), cex = 0.8)

G <- diag(2)
y <- c(2.4, -1.9)
xhatf <- xhat + Sigma %*% t(G) %*% solve(G %*% Sigma %*% t(G) + R) %*%
  (y - G %*% xhat)
Sigmaf <- Sigma - Sigma %*% t(G) %*% solve(G %*% Sigma %*% t(G) + R) %*%
  G %*% Sigma

# [fig-kf-post]
z3 <- outer(x1, x2, f, mean = c(xhatf), varcov = Sigmaf)
contour(x1, x2, z3, xlab = expression("x"[1]), ylab = expression("x"[2]), asp = 1, drawlabels = FALSE, lwd = 1.5)
points(xhatf[1], xhatf[2], pch = 19)
text(0.97, -2.55, labels = expression(hat(x)[f]), cex = 0.8)
lb <- "grey45"
contour(x1, x2, z, add = TRUE, col = lb, drawlabels = FALSE)
points(0.2, -0.2, pch = 19, col = lb)
text(-0.65, 0.65, labels = expression(hat(x)), col = lb, cex = 0.8)
contour(x1, x2, z2, add = TRUE, col = lb, drawlabels = FALSE, lty = 2)
points(2.4, -1.9, pch = 19, col = lb)
text(3.1, -2.6, labels = "y", col = lb, cex = 0.8)

A <- matrix(c(
  1.2, 0,
  0, -0.2
), ncol = 2)
Q <- 0.3 * Sigma
K <- A %*% Sigma %*% t(G) %*% solve(G %*% Sigma %*% t(G) + R)
xhatnew <- A %*% xhat + K %*% (y - G %*% xhat)
Sigmanew <- A %*% Sigma %*% t(A) - K %*% G %*% Sigma %*% t(A) + Q

# [fig-kf-predict]
z4 <- outer(x1, x2, f, mean = c(xhatnew), varcov = Sigmanew)
contour(x1, x2, z4, xlab = expression("x"[1]), ylab = expression("x"[2]), asp = 1, drawlabels = FALSE, lwd = 1.5)
points(xhatnew[1], xhatnew[2], pch = 19)
text(2, 1.57, labels = expression(hat(x)[new]), cex = 0.8)
contour(x1, x2, z3, add = TRUE, col = lb, drawlabels = FALSE, lty = 3)
points(xhatf[1], xhatf[2], pch = 19, col = lb)
text(0.97, -2.55, labels = expression(hat(x)[f]), col = lb, cex = 0.8)
contour(x1, x2, z, add = TRUE, col = lb, drawlabels = FALSE)
points(0.2, -0.2, pch = 19, col = lb)
text(-0.65, 0.65, labels = expression(hat(x)), col = lb, cex = 0.8)
contour(x1, x2, z2, add = TRUE, col = lb, drawlabels = FALSE, lty = 2)
points(2.4, -1.9, pch = 19, col = lb)
text(3.1, -2.6, labels = "y", col = lb, cex = 0.8)

# ---- Particle Learning for Poisson Mixture Models --------------------------

set.seed(8) # Ovi
# Simulate data (500 observations)
n_obs <- 500
true_z <- sample(1:2, n_obs, replace = TRUE, prob = c(0.7, 0.3))
y <- ifelse(true_z == 1, rpois(n_obs, 2), rpois(n_obs, 10))

# [fig-mixture-counts]
# Relative frequencies of the counts in each mixture component and in the mixture
k <- 0:23
freq <- function(v) tabulate(v + 1, nbins = length(k)) / length(v)
plot(k, freq(y[true_z == 1]), type = "b", pch = 16, xlab = "y", ylab = "Relative frequency", col = 4, lwd = 2, ylim = c(0, 0.4))
lines(k, freq(y[true_z == 2]), type = "b", pch = 17, col = 2, lwd = 2, lty = 2)
lines(k, freq(y), type = "b", pch = 15, col = 1, lwd = 2, lty = 3)
legend("topright", legend = expression("Component 1 (" * lambda == 2 * ")", "Component 2 (" * lambda == 10 * ")", "Mixture"), col = c(4, 2, 1), pch = c(16, 17, 15), lwd = 2, lty = 1:3)

# [pl-mixture-code]
# (the book does not run this chunk when it builds; its output is kept in results/15-forecasting/fig-pl-mixture-*)
# Model parameters
m <- 2 # Number of components
alpha <- c(1, 1) # Gamma prior shape parameters
beta <- c(1, 1) # Gamma prior rate parameters
gamma <- c(1, 1) # Dirichlet prior parameters
n_particles <- 1000 # Number of particles

# Initialize particles
particles <- lapply(1:n_particles, function(i) {
  list(
    s = c(0, 0), # Sufficient statistics (sum of y in each component)
    n = c(0, 0)
  ) # Counts per component
})

# Store posterior samples
posterior_lambda <- matrix(0, nrow = n_obs, ncol = m)
posterior_weights <- matrix(0, nrow = n_obs, ncol = m)

# Particle Learning algorithm
for (t in 1:n_obs) {
  y_t <- y[t]
  log_weights <- numeric(n_particles)

  # 1. Compute weights using posterior predictive
  for (i in 1:n_particles) {
    total_obs <- sum(particles[[i]]$n)
    weight_components <- (particles[[i]]$n + gamma) / (total_obs + sum(gamma))

    # Predictive for each component (Poisson-Gamma: negative binomial)
    pred_prob <- sapply(1:m, function(j) {
      shape_post <- alpha[j] + particles[[i]]$s[j]
      rate_post <- beta[j] + particles[[i]]$n[j]
      dnbinom(y_t, size = shape_post, prob = rate_post / (rate_post + 1))
    })

    log_weights[i] <- log(sum(weight_components * pred_prob))
  }

  # Normalize weights
  max_logw <- max(log_weights)
  weights <- exp(log_weights - max_logw)
  weights <- weights / sum(weights)

  # 2. Resample particles
  idx <- sample(1:n_particles, size = n_particles, replace = TRUE, prob = weights)
  particles <- particles[idx]

  # 3. Propagate state
  for (i in 1:n_particles) {
    # Compute allocation probabilities
    alloc_probs <- sapply(1:m, function(j) {
      shape_post <- alpha[j] + particles[[i]]$s[j]
      rate_post <- beta[j] + particles[[i]]$n[j]
      log_prior <- log(particles[[i]]$n[j] + gamma[j]) - log(sum(particles[[i]]$n) + sum(gamma))
      log_lik <- dnbinom(y_t, size = shape_post, prob = rate_post / (rate_post + 1), log = TRUE)
      exp(log_prior + log_lik)
    })
    alloc_probs <- alloc_probs / sum(alloc_probs)

    # Sample component allocation
    k <- sample(1:m, size = 1, prob = alloc_probs)

    # Update sufficient statistics
    particles[[i]]$s[k] <- particles[[i]]$s[k] + y_t
    particles[[i]]$n[k] <- particles[[i]]$n[k] + 1
  }

  # 4. Learn parameters (store posterior means)
  lambda_samples <- t(sapply(particles, function(p) {
    (alpha + p$s) / (beta + p$n)
  }))
  weight_samples <- t(sapply(particles, function(p) {
    (gamma + p$n) / sum(gamma + p$n)
  }))

  posterior_lambda[t, ] <- colMeans(lambda_samples)
  posterior_weights[t, ] <- colMeans(weight_samples)
}

# Plot the results
library(ggplot2)
# Convert posterior estimates to data frames for ggplot
posterior_df <- data.frame(
  Observation = 1:n_obs,
  Lambda1 = posterior_lambda[, 1],
  Lambda2 = posterior_lambda[, 2],
  Weight1 = posterior_weights[, 1],
  Weight2 = posterior_weights[, 2]
)
# Plot Lambda parameters
ggplot(posterior_df, aes(x = Observation)) +
  geom_hline(yintercept = c(2, 10), linetype = "dotted", linewidth = 0.3) +
  geom_line(aes(y = Lambda1, colour = "Component 1", linetype = "Component 1"), linewidth = 0.8) +
  geom_line(aes(y = Lambda2, colour = "Component 2", linetype = "Component 2"), linewidth = 0.8) +
  scale_colour_manual(values = book_colors[c(4, 2)]) +
  scale_linetype_manual(values = c("solid", "dashed")) +
  labs(x = "Observation", y = expression(lambda), colour = NULL, linetype = NULL) +
  theme(panel.grid.major.y = element_blank(), legend.position = "bottom", legend.key.width = unit(1, "cm"))

# Plot Weights
ggplot(posterior_df, aes(x = Observation)) +
  geom_hline(yintercept = c(0.3, 0.7), linetype = "dotted", linewidth = 0.3) +
  geom_line(aes(y = Weight1, colour = "Component 1", linetype = "Component 1"), linewidth = 0.8) +
  geom_line(aes(y = Weight2, colour = "Component 2", linetype = "Component 2"), linewidth = 0.8) +
  scale_colour_manual(values = book_colors[c(4, 2)]) +
  scale_linetype_manual(values = c("solid", "dashed")) +
  labs(x = "Observation", y = "Weight", colour = NULL, linetype = NULL) +
  theme(panel.grid.major.y = element_blank(), legend.position = "bottom", legend.key.width = unit(1, "cm"))
