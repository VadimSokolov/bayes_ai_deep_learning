# Code of chapter: Model Selection
# Every R chunk of the chapter in book order, including the ones the book does not print. Chunks the book does not run are commented out.
# Run from the book folder: Rscript code/16-select.R. Data are read from the data folder. Figures go to the graphics device (Rplots.pdf under Rscript).
# Data: data/babyboom.csv

source("code/common.R")

# ---- Normal Q-Q Plot -------------------------------------------------------

# [fig-qqplot]
babyboom <- read.csv("data/babyboom.csv")
qqnorm(babyboom$wt, main = "", ylab = "Weight (g)")
qqline(babyboom$wt, lwd = 2)

# [fig-qqplot-gender]
g <- babyboom %>%
    filter(gender == "girl") %>%
    pull(wt)
b <- babyboom %>%
    filter(gender == "boy") %>%
    pull(wt)
qqnorm(g, main = "", ylab = "Weight (g)", ylim = c(1500, 4500))
qqline(g)
qqnorm(b, main = "", ylab = "Weight (g)", ylim = c(1500, 4500))
qqline(b)

# [fig-births]
hr <- ceiling(babyboom$running.time / 60)
BirthsByHour <- tabulate(hr)
# Number of hours with 0, 1, 2, 3, 4 births
ObservedCounts <- table(BirthsByHour)
# Average number of births per hour
BirthRate <- sum(BirthsByHour) / 24
# Expected counts for Poisson distribution, the last bin holds 4 or more births
ExpectedCounts <- c(dpois(0:3, BirthRate),
  ppois(3, BirthRate, lower.tail = FALSE)) * 24
# bind into matrix for plotting
ObsExp <- rbind(ObservedCounts, ExpectedCounts)
barplot(ObsExp, names = c(0:3, "4+"), beside = TRUE,
  legend = c("Observed", "Expected"),
  args.legend = list(bty = "n", cex = 0.7),
  xlab = "Births per hour", ylab = "Number of hours")

# [fig-births-qq]
# birth intervals
birthinterval <- diff(babyboom$running.time)
# quantiles of standard exponential distribution (rate=1)
exponential.quantiles <- qexp(ppoints(43))
qqplot(exponential.quantiles, birthinterval,
       xlab = "Exponential quantiles", ylab = "Time between births (minutes)")
lmb <- mean(birthinterval)
lines(exponential.quantiles, exponential.quantiles * lmb) # Overlay a line

# ---- Hard Function ---------------------------------------------------------

x <- seq(-2, 2, by = 0.01)
y <- 1 / (1 + 25 * x^2)
# Approximate with polynomial of degree 1 and 2
m1 <- lm(y ~ x)
m2 <- lm(y ~ poly(x, 2))
# Approximate with polynomial of degree 20 and 5
m20 <- lm(y ~ poly(x, 20))
m5 <- lm(y ~ poly(x, 5))

# [fig-runge]
x <- seq(-3, 3, by = 0.01)
y <- 1 / (1 + 25 * x^2)
plot(x, y, type = "l", lwd = 2, ylim = c(-0.2, 1))
abline(v = c(-2, 2), col = "gray60")
lines(x, predict(m1, list(x = x)), lwd = 2, col = "grey40", lty = 3)
lines(x, predict(m2, list(x = x)), lwd = 2, col = "grey40", lty = 2)
lines(x, predict(m5, list(x = x)), lwd = 2, col = "grey40", lty = 4)
lines(x, predict(m20, list(x = x)), lwd = 2, col = 4, lty = 5)
legend(0.6, 1.02, legend = c("f(x)", "degree 1", "degree 2", "degree 5", "degree 20"), col = c(1, "grey40", "grey40", "grey40", 4), lty = c(1, 3, 2, 4, 5), lwd = 2, seg.len = 3)
