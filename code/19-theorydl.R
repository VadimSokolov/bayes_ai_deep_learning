# Code of chapter: Theory of Deep Learning
# Every R chunk of the chapter in book order, including the ones the book does not print. Chunks the book does not run are commented out.
# Run from the book folder: Rscript code/19-theorydl.R. Data are read from the data folder. Figures go to the graphics device (Rplots.pdf under Rscript).

source("code/common.R")

# ---- Double Descent --------------------------------------------------------

# [fig-double-descent]
p <- seq(0, 40, 0.1)
r <- ifelse(p < 20, (p - 10)^2, 100 * exp(-(p - 20) / 4))
plot(p, r, type = "l", lwd = 1.5, xlab = "Number of parameters", ylab = "Loss")
points(c(10, 20.5, 33.3), c(0, 88, 3.6), pch = 16)
text(c(6.8, 21.2, 30), c(40, 88, 22), c("Parametric model", "Semi-parametric model", "Non-parametric model"), cex = 0.7, adj = c(0, 0.5))
