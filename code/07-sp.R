# Code of chapter: Stochastic Processes
# Every R chunk of the chapter in book order, including the ones the book does not print. Chunks the book does not run are commented out.
# Run from the book folder: Rscript code/07-sp.R. Data are read from the data folder. Figures go to the graphics device (Rplots.pdf under Rscript).
# Data: data/sea_bubble.csv

source("code/common.R")

# ---- Brownian Motion -------------------------------------------------------

# [fig-brownian]
# Brownian Motion
set.seed(92)
t <- seq(0, 1, 0.001)
bm <- function() c(0, cumsum(rnorm(1000, 0, sqrt(0.001))))
plot(t, bm(),
  type = "l", xlab = "Time t", las = 1,
  ylab = expression(B[t]), lwd = 1.2, ylim = c(-1.4, 2.1)
)
lines(t, bm(), lwd = 1.2, col = "grey55")
lines(t, bm(), lwd = 1.2, col = 4, lty = 2)

# ---- Poisson Process -------------------------------------------------------

# Poisson Process with rate lambda = 5
set.seed(92)
lambda <- 5
T_max <- 1

# Event times: cumulative sums of exponential waiting times, kept up to T_max
simulate_poisson <- function(lambda, T_max) {
  times <- cumsum(rexp(100, rate = lambda))
  times[times <= T_max]
}

# [fig-poisson]
paths <- lapply(1:3, function(i) simulate_poisson(lambda, T_max))
plot(NULL, xlim = c(0, T_max), ylim = c(0, max(lengths(paths)) + 1),
  xlab = "Time t", ylab = expression(N[t]), las = 1)
for (i in 1:3) {
  x <- paths[[i]]
  lines(c(0, x, T_max), c(0, seq_along(x), length(x)), type = "s", lwd = 1.5,
    col = c("black", "grey55", palette()[4])[i], lty = c(1, 1, 2)[i])
}

# ---- Newton and the South Sea Bubble ---------------------------------------

# [fig-south-sea-prices]
d <- read.csv("data/sea_bubble.csv", header = TRUE)
d$date <- as.Date(d$Gregorian.Date, format = "%d-%m-%Y")
# head(d)
d <- d[order(d$date), ]
plot(d$date, d[, 5], type = "n", xlab = "", ylab = "Share price (pounds)", ylim = c(0, 1000), xaxt = "n", las = 1)
ticks <- seq(as.Date("1719-10-01"), by = "3 months", length.out = 5)
axis.Date(1, at = ticks, format = "%b %Y")
cols <- c("black", "grey55", palette()[4], palette()[4])
for (i in 1:4) {
  ok <- !is.na(d[, c(5, 2, 3, 4)[i]])
  lines(d$date[ok], d[ok, c(5, 2, 3, 4)[i]], col = cols[i], lty = c(1, 1, 2, 3)[i], lwd = c(2.5, 1.5, 1.5, 1.8)[i])
}
legend("topleft", legend = c("South Sea Company", "Bank of England", "Royal African Company", "Old East India Company"), col = cols, lty = c(1, 1, 2, 3), lwd = c(2.5, 1.5, 1.5, 1.8))
