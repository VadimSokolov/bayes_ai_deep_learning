# Code of chapter: Unreasonable Effectiveness of Data
# Every R chunk of the chapter in book order, including the ones the book does not print. Chunks the book does not run are commented out.
# Run from the book folder: Rscript code/10-data.R. Data are read from the data folder. Figures go to the graphics device (Rplots.pdf under Rscript).
# Data: data/boscovich.csv
# Packages: knitr

source("code/common.R")

# ---- Boscovich and Shape of Earth ------------------------------------------

# [tbl-boscovich-data]
d <- read.csv("data/boscovich.csv")
d$Latitude <- sprintf("%.2f", d$Latitude)
knitr::kable(d, col.names = c("Location", "Latitude", "Arc length", "$10^4 \\sin^2\\theta$"), align = "lrrr")

# [tbl-boscovich-slopes]
d <- read.csv("data/boscovich.csv")
sl <- matrix(NA, 5, 5)
for (i in 2:5) {
    for (j in 1:(i - 1)) {
        dx <- d$sin2Latitude[i] - d$sin2Latitude[j]
        dy <- d$ArcLength[i] - d$ArcLength[j]
        sl[i, j] <- dy / dx
    }
}
rownames(sl) <- d$Location
colnames(sl) <- d$Location
m <- sl[-1, -5]
tab <- ifelse(m < 0, sprintf("$-%.4f$", -m), sprintf("%.4f", m))
tab[is.na(m)] <- ""
dimnames(tab) <- dimnames(m)
knitr::kable(tab, align = "rrrr")

# [fig-boscovich-pairs]
plot(d$sin2Latitude, d$ArcLength, type = "n", yaxt = "n", ylab = "Arc length (toises)", xlab = expression("Transformed latitude, " * 10^4 ~ sin^2 ~ theta), ylim = c(56700, 57800), xlim = c(-30, 8590))
axis(2, at = seq(56800, 57600, 400))
for (i in 1:4) {
    for (j in (i + 1):5) {
        slope <- (d$ArcLength[i] - d$ArcLength[j]) / (d$sin2Latitude[i] - d$sin2Latitude[j])
        intercept <- d$ArcLength[i] - slope * d$sin2Latitude[i]
        abline(a = intercept, b = slope, col = "grey50", lwd = 0.8, lty = 2)
    }
}
points(d$sin2Latitude, d$ArcLength, pch = 16)
text(d$sin2Latitude, d$ArcLength, labels = d$Location, pos = c(3, 3, 1, 1, 2), offset = c(0.6, 0.6, 0.6, 1.2, 0.6), cex = 0.7)

# [fig-Boscovich]
d <- read.csv("data/boscovich.csv")
plot(d$sin2Latitude, d$ArcLength, ylab = "Arc length (toises)", xlab = expression(10^4 ~ sin^2 ~ theta), pch = 16, ylim = c(56700, 57450), xlim = c(-30, 8590))
abline(56751, 0.06670097, lwd = 2, lty = 2)
plot(d$sin2Latitude, d$ArcLength, ylab = "Arc length (toises)", xlab = expression(10^4 ~ sin^2 ~ theta), pch = 16, ylim = c(56700, 57450), xlim = c(-30, 8590))
abline(lm(ArcLength ~ sin2Latitude, data = d), lwd = 2)
abline(56751, 0.06670097, lwd = 2, lty = 2)
legend("topleft", c("Least squares", "Average slope"), lty = c(1, 2), lwd = 2)
