# Redraws the posterior histograms of the horse racing model from the stored draws of code/13-logistic-benter.R.
# Run from the book folder: Rscript misc/diagrams/13-logistic-posterior.R
source("code/common.R")
r <- readRDS("results/13-logistic/bayesian-betting-results.rds")
png("fig/diagrams/13-logistic-posterior.png", width = 5.5, height = 2, units = "in", res = 300, pointsize = 12)
book_par()
par(mfrow = c(1, 3), mar = c(2.5, 2.5, 0.3, 0.5), cex = 1)
labels <- c("Intercept", "Public probability (scaled)", "Field size (scaled)")
for (j in 1:3) {
  draws <- r$results$beta[, j]
  hist(draws, breaks = 30, freq = FALSE, main = "", xlab = labels[j], ylab = if (j == 1) "Density" else "", col = "grey80", border = "white")
  if (j == 3) axis(1, at = 0, labels = "0")
  abline(v = mean(draws), lwd = 2)
  abline(v = quantile(draws, c(0.025, 0.975)), lty = 3, lwd = 1.5)
}
invisible(dev.off())
