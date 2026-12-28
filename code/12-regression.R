# Code of chapter: Linear Regression
# Every R chunk of the chapter in book order, including the ones the book does not print. Chunks the book does not run are commented out.
# Run from the book folder: Rscript code/12-regression.R. Data are read from the data folder. Figures go to the graphics device (Rplots.pdf under Rscript).
# Data: data/SaratogaHouses.csv, data/keynes.csv, data/mammals.csv, data/newfood.csv, data/oj.csv, data/pga-2000.csv
# Packages: knitr, quantmod, zoo

source("code/common.R")

# ---- Housing Price Prediction ----------------------------------------------

# [plothouses]
d <- read.csv("data/SaratogaHouses.csv")
d$price <- d$price / 1000
d$livingArea <- d$livingArea / 1000

# [lm-houses]
l <- lm(price ~ livingArea, data = d)

coef(l)

# [fig-houses-fit]
plot(d$livingArea, d$price, pch = 20, col = 3, xlab = "Living area (1000 sq ft)", ylab = "Price ($1000)", cex = 0.6)
abline(l, lwd = 2)
# Draw a line between the two points
x <- 2.2
yhat <- x * coef(l)[2] + coef(l)[1]
lines(c(x, x), c(0, yhat), lwd = 2, lty = 2)
lines(c(0, x), c(yhat, yhat), lwd = 2, lty = 2)
text(x + 2.3, yhat - 150, expression(hat(y) == "262.3"), cex = 1)
arrows(x + 1.7, yhat - 120, x + 0.08, yhat - 15, length = 0.08, lwd = 1.5)

y <- d$price
Psi <- cbind(1, d$livingArea)
lhs <- t(Psi) %*% Psi
rhs <- t(Psi) %*% y
beta <- solve(lhs, rhs)
beta[, 1]

# ---- Keynes Investment Performance -----------------------------------------

# [keynes]
keynes <- read.csv("data/keynes.csv", header = T)
knitr::kable(head(keynes))

# [keynes-returns]
attach(keynes)
# Plot the data
plot(Year, Keynes, type = "l", lwd = 1.5, ylab = "Annual return (%)")
mean(Keynes)

# [fig-keynes-plot]
plot(Market, Keynes, xlab = "Market return (%)", ylab = "Keynes return (%)",
  bg = "lightblue", pch = 21, cex = 0.8)
model <- lm(Keynes ~ Market)
abline(model, lwd = 2)

coef(model)
model %>%
  tidy() %>%
  knitr::kable(digits = 2)

Keynes <- Keynes - Rate
Market <- Market - Rate
modelnew <- lm(Keynes ~ Market)
modelnew %>%
  tidy() %>%
  knitr::kable(digits = 2)

# ---- House Prices ----------------------------------------------------------

d <- read.csv("data/SaratogaHouses.csv")
d$price <- d$price / 1000
d$livingArea <- d$livingArea / 1000
l <- lm(price ~ livingArea, data = d)
l %>%
  tidy() %>%
  kable()

# [fig-simbeta]
set.seed(92) # Kuzy
d <- read.csv("data/SaratogaHouses.csv")
d$price <- d$price / 1000
d$livingArea <- d$livingArea / 1000
plot(d$livingArea, d$price,
  col = 3, xlab = "Living area (1000 sq ft)",
  ylab = "Price ($1000)", pch = 20, cex = 0.6
)
for (i in 1:10) {
  # Sample with replacement
  dnew <- d[sample(1:nrow(d), replace = T), ]
  # Fit a linear model
  l <- lm(price ~ livingArea, data = dnew, subset = sample(1:nrow(d), 100))
  abline(l, lwd = 0.8)
}

set.seed(92) # Kuzy
# Read housing data
d <- read.csv("data/SaratogaHouses.csv")
d$price <- d$price / 1000
d$livingArea <- d$livingArea / 1000
# Simulate 1000 samples
n <- 1000
# Create a matrix to store the results
beta <- matrix(0, nrow = n, ncol = 2)
for (i in 1:n) {
  # Sample with replacement
  dnew <- d[sample(1:nrow(d), replace = T), ]
  # Fit a linear model
  l <- lm(price ~ livingArea, data = dnew)
  # Store the coefficients
  beta[i, ] <- coef(l)
}

# [fig-resample-coef]
fit <- lm(price ~ livingArea, data = d)
# Plot the results
plot(beta[, 1], beta[, 2], col = "grey50", xlab = "Intercept ($1000)", ylab = "Slope ($1000 per 1000 sq ft)", cex = 0.5)
abline(h = coef(fit)[2], lty = 2)
abline(v = coef(fit)[1], lty = 2)
hist(beta[, 2], col = "lightblue", xlab = "Slope ($1000 per 1000 sq ft)", main = "", freq = F)

# ---- Google vs S&P 500 -----------------------------------------------------

getSymbols(Symbols = c("GOOG", "SPY"), from = "2017-01-03", to = "2023-12-29")
gret <- as.numeric(dailyReturn(GOOG))
spyret <- as.numeric(dailyReturn(SPY))
l <- lm(gret ~ spyret)
tidy(l) %>% knitr::kable(digits = 4)

plot(spyret, gret, pch = 16, cex = 0.5, col = "grey55", xlab = "SPY daily return", ylab = "Google daily return")
abline(l, lwd = 2)

alpha <- coef(l)[1]
beta <- coef(l)[2]
# Calculate the expected return
alpha + beta * 0.1

# [tbl-googspy]
getSymbols(Symbols = c("GOOG", "SPY"), from = "2005-01-03", to = "2016-12-29")
gret <- as.numeric(dailyReturn(GOOG))
spyret <- as.numeric(dailyReturn(SPY))
l <- lm(gret ~ spyret)
tidy(l) %>% knitr::kable(digits = 4)

# [fig-googspy]
plot(spyret, gret, pch = 16, cex = 0.5, col = "grey55", xlab = "SPY daily return", ylab = "Google daily return")
abline(l, lwd = 2)

# ---- Logarithmic and Power Transformations ---------------------------------

# [fig-aapl]
library(quantmod)
getSymbols(Symbols = "AAPL", from = "2000-01-01", to = "2023-12-31", auto.assign = TRUE) |> invisible()
plot(zoo::index(AAPL), as.numeric(AAPL$AAPL.Adjusted), type = "l", log = "y", xlab = "Year", ylab = "Adjusted price ($, log scale)")

# [fig-compound]
ns <- 1:100
r <- 1
plot(ns, (1 + r / ns)^ns, type = "l", lwd = 2, ylim = c(2, 2.8), xlab = "Payments per year, n", ylab = "Growth factor after one year")
abline(h = exp(r), col = 3, lty = 2)
text(95, exp(r) + 0.05, "e")

# ---- World's Smartest Mammal -----------------------------------------------

mammals <- read.csv("data/mammals.csv")
knitr::kable(head(mammals))

# [mammals]
attach(mammals)
model <- lm(Brain ~ Body)
plot(Body, Brain, pch = 21, bg = "lightblue", xlab = "Body weight (kg)",
  ylab = "Brain weight (g)", ylim = c(0, 6600))
abline(model, lwd = 1.5)

# [fig-mammals]
plot(model$fitted.values, model$residuals, pch = 21, bg = "lightblue", xlab = "Fitted y", ylab = "Residuals", lab = c(5, 3, 7))
abline(h = 0, col = 2, lwd = 2)
plot(Brain, model$fitted.values, pch = 21, bg = "lightblue", xlab = "True y", ylab = "Fitted y")
abline(a = 0, b = 1, col = 2, lwd = 2)

# [mammals2]
model <- lm(log(Brain) ~ log(Body), data = mammals)
model %>%
  tidy() %>%
  knitr::kable(digits = 2)

# [fig-mammalslog]
plot(model$fitted.values, model$residuals, pch = 21, bg = "lightblue", xlab = "Fitted log y", ylab = "Residuals")
abline(h = 0, col = 2, lwd = 2)
plot(log(Brain), model$fitted.values, pch = 21, bg = "lightblue", xlab = "True log y", ylab = "Fitted log y")
abline(a = 0, b = 1, col = 2, lwd = 2)

# [tbl-mammals-outliers]
# res = rstudent(model)
res <- model$residuals / sd(model$residuals)
outliers <- order(res, decreasing = TRUE)[1:10]
cbind(mammals[outliers, ],
  Std.Res = res[outliers], Residual = model$residuals[outliers],
  Fit = exp(model$fitted.values[outliers])
) %>% knitr::kable(digits = 2, col.names = c("Mammal", "Brain", "Body", "Standardized residual", "Residual", "Fit"))

abs(model$fitted.values[11] - log(6.4)) / sd(model$residuals)

# ---- Newfood ---------------------------------------------------------------

# [newfood]
newfood <- read.csv("data/newfood.csv")
attach(newfood)
knitr::kable(head(newfood[, 1:6]))
# correlation matrix
cm <- cor(cbind(sales, price, adv, locat, income, svol))
cm[upper.tri(cm, diag = TRUE)] <- NA
options(knitr.kable.NA = "")
as.table(round(cm[-1, -6], 3)) %>% knitr::kable()

# [abtable]
as.table(round(cm[2:4, 1:3], 3)) %>% knitr::kable()
options(knitr.kable.NA = NULL)

# [newfood-lm1]
model <- lm(sales ~ price + adv + locat)
model %>%
  tidy() %>%
  knitr::kable(digits = 2)

# [newfood-lm]
model <- lm(log(sales) ~ log(price) + adv + locat +
  log(income) + log(svol))
model %>%
  tidy() %>%
  knitr::kable(digits = 2)

# [oj-lm-log]
modelnew <- lm(log(sales) ~ log(price) + adv + log(income) + log(svol))
modelnew %>%
  tidy() %>%
  knitr::kable(digits = 2)
newdata <- data.frame(price = 30, adv = 1, income = 8, svol = 34)
predict.lm(modelnew, newdata, interval = "prediction", level = 0.99)

# ---- Interactions ----------------------------------------------------------

# (the book does not run this chunk when it builds; it has no output in the book, and it is commented out here: remove the comment marks to run it)
# model <- lm(y ~ x1 * x2)

# (the book does not run this chunk when it builds; it has no output in the book, and it is commented out here: remove the comment marks to run it)
# model <- lm(y ~ x1:x2)

# ---- Orange Juice ----------------------------------------------------------

# [oj-lm]
oj <- read.csv("data/oj.csv")
knitr::kable(oj[ave(oj$week, oj$brand, FUN = seq_along) <= 2, 1:6], digits = 2, row.names = FALSE)
model <- lm(logmove ~ log(price) * feat, data = oj)
model %>%
  tidy() %>%
  knitr::kable(digits = 2)
model <- lm(log(price) ~ brand - 1, data = oj)
model %>%
  tidy() %>%
  knitr::kable(digits = 4)

# [fig-oj-brands]
brandname <- c("Dominick's", "Minute Maid", "Tropicana")
brandcol <- c("gray45", "gray62", "gray78")
brandpch <- c(1, 2, 3)
oj$brand <- factor(oj$brand)
boxplot(log(price) ~ brand, data = oj, col = "grey90", xlab = "Brand", ylab = "Log price", names = brandname)
plot(logmove ~ log(price), data = oj, col = brandcol[oj$brand], pch = brandpch[oj$brand], cex = 0.4, xlab = "Log price", ylab = "Log ounces sold")

# [plot-oj-lm]
plot(exp(logmove) / 1000 ~ price, data = oj, col = brandcol[oj$brand], pch = brandpch[oj$brand], cex = 0.4, xlab = "Price ($)", ylab = "Ounces sold (thousands)")
legend("topright", brandname, col = brandcol, pch = brandpch)

# [lines-smoothed1]
l1 <- loess(logmove ~ price, data = oj, span = 2)
smoothed1 <- predict(l1)
ind <- order(oj$price)
plot(logmove ~ price, data = oj, col = brandcol[oj$brand],
  pch = brandpch[oj$brand], cex = 0.4, ylim = c(4, 16), xlab = "Price ($)",
  ylab = "Log ounces sold")
lines(smoothed1[ind], x = oj$price[ind], lwd = 2)
legend("topright", brandname, col = brandcol, pch = brandpch, horiz = TRUE)

# [lines-smoothed2]
plot(logmove ~ log(price), data = oj, col = brandcol[oj$brand], pch = brandpch[oj$brand], cex = 0.4, ylim = c(4, 16), xlab = "Log price", ylab = "Log ounces sold")
for (i in 1:3) {
  brand_data <- oj[oj$brand == levels(oj$brand)[i], ]
  l2 <- lm(logmove ~ log(price), data = brand_data)
  smoothed2 <- predict(l2)
  ind <- c(which.min(brand_data$price), which.max(brand_data$price))
  lines(smoothed2[ind], x = log(brand_data$price[ind]), lty = i, lwd = 2)
}
legend("topright", brandname, pch = brandpch, lty = 1:3, horiz = TRUE)

# [lm-logmove]
lm(logmove ~ log(price), data = oj) %>%
  tidy() %>%
  knitr::kable(digits = 2)

# [lm-logmove1]
lm(logmove ~ log(price) + feat + brand, data = oj) %>%
  tidy() %>%
  knitr::kable(digits = 2)

# [lm-logmove2]
ojreg <- lm(logmove ~ log(price) * feat, data = oj)
ojreg %>%
  tidy() %>%
  knitr::kable(digits = 2)

# [fig-oj-box]
for (b in c("dominicks", "minute.maid", "tropicana")) {
  boxplot(price ~ feat,
    data = oj[oj$brand == b, ], col = c("white", "grey70"), ylim = range(oj$price),
    xlab = "Featured", ylab = "Price ($)", names = c("No", "Yes"), outcex = 0.6
  )
}

# ---- Categorical Variables and Dummy Encoding ------------------------------

lm(logmove ~ log(price) + brand, data = oj) %>%
  tidy() %>%
  knitr::kable(digits = 2)

# ---- Golf Performance Data -------------------------------------------------

# [load-pga-data]
d00 <- read_csv("data/pga-2000.csv")

# [pga-lm]
model00 <- lm(money ~ nevents + drivedist + gir + avgputts, data = d00)
model00 %>%
  tidy() %>%
  knitr::kable(digits = c(0, 0, 0, 2, 2), format.args = list(big.mark = ","))

# [fig-pga-resid]
hist(rstandard(model00),
  breaks = 20, col = "lightblue",
  xlab = "Standardized Residual", main = ""
)
arrows(x0 = 7.5, y0 = 22 - strheight("Tiger Woods"), x1 = 8.5, y1 = 2, length = 0.1)
text(x = 7, y = 22, labels = "Tiger Woods", cex = 0.7)

# [pga-lm-log-1]
model00log <- lm(log(money) ~ nevents + drivedist + gir + avgputts, data = d00)
model00log %>%
  tidy() %>%
  knitr::kable(digits = 2)

# [pga-lm-log-hist]
hist(rstandard(model00log),
  breaks = 20, col = "lightblue",
  xlab = "Standardized Residual", main = ""
)
arrows(x0 = 3, y0 = 20, x1 = 3.2, y1 = 2, length = 0.1)
text(x = 2.6, y = 22, labels = "Notah Begay III", cex = 0.7)

# [pga-lm-final]
m1 <- lm(formula = log(money) ~ drivedist + gir + avgputts, data = d00)
m1 %>%
  tidy() %>%
  knitr::kable(digits = 3)

# [Over-Performers]
ind <- which(rstandard(m1) > 2)
tb <- data.frame(Name = d00$name[ind], Money = d00$money[ind], Predicted = exp(m1$fitted.values[ind]))
tb$Ratio <- tb$Money / tb$Predicted
knitr::kable(tb, caption = "Over-Performers", align = "lrrr", digits = c(0, 0, 0, 2), format.args = list(big.mark = ","), row.names = FALSE)

# [Under-Performers]
ind <- which(rstandard(m1) < -2)
tb <- data.frame(Name = d00$name[ind], Money = d00$money[ind], Predicted = exp(m1$fitted.values[ind]))
tb$Ratio <- tb$Money / tb$Predicted
knitr::kable(tb, caption = "Under-Performers", align = "lrrr", digits = c(0, 0, 0, 2), format.args = list(big.mark = ","), row.names = FALSE)

# ---- Posterior Distribution for Simple Linear Regression -------------------

# [fig-bayes-lm]
set.seed(1)
n <- 10
x <- runif(n, -1, 1)
y <- 0.4 + 0.8 * x + rnorm(n)
X <- cbind(1, x)
A <- crossprod(X) + diag(2)
bbar <- solve(A, crossprod(X, y))
prior <- mvrnorm(20, c(0, 0), diag(2))
post <- mvrnorm(20, bbar, solve(A))
for (b in list(prior, post)) {
  plot(NULL, xlim = c(-1, 1), ylim = c(-3, 3), xlab = "x", ylab = "y")
  for (i in 1:20) abline(b[i, 1], b[i, 2], col = "gray60")
  if (identical(b, post)) points(x, y, pch = 16)
}
