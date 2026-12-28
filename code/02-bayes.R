# Code of chapter: Bayes' Rule
# Every R chunk of the chapter in book order, including the ones the book does not print. Chunks the book does not run are commented out.
# Run from the book folder: Rscript code/02-bayes.R. Data are read from the data folder. Figures go to the graphics device (Rplots.pdf under Rscript).
# Data: data/pres_polls.csv
# Packages: dplyr, knitr, scales, usmap

source("code/common.R")

# ---- Nakamura's Alleged Cheating -------------------------------------------

# [nakamura]
q <- 0.8916
p <- dbinom(45, 46, q)
N <- 10000
odds <- p * N
print(1 / (1 + odds))
print(N * p / (N * p + 1))

# [fig-n-p]
N <- seq(500, 10000, by = 250)
plot(99 / N, N, xlab = "Probability of the streak, p", ylab = "Prior odds of innocence, N",
     type = "l", lwd = 2, xlim = c(0, 0.2), ylim = c(0, 10000), yaxt = "n")
axis(2, at = seq(0, 10000, 2500), gap.axis = 0.1)

# ---- Birds at a Feeder -----------------------------------------------------

# [naivebayes-birds]
N <- c(Sparrow = 500, Finch = 300, Cardinal = 200)
yes <- rbind(Sparrow = c(450, 30, 0), Finch = c(240, 150, 15),
             Cardinal = c(20, 160, 180))
x <- c(small = 1, red = 1, crested = 0)
posterior <- function(add) {
  p <- (yes + add) / (N + 2 * add)
  lik <- apply(p, 1, function(r) prod(r^x * (1 - r)^(1 - x)))
  score <- N / sum(N) * lik
  score / sum(score)
}
round(rbind(counts = posterior(0), smoothed = posterior(1)), 3)

# ---- Dirichlet Distribution ------------------------------------------------

# [obama]
# Source: "http://www.electoral-vote.com/evp2012/Pres/pres_polls.csv"
election.2012 <- read.csv("data/pres_polls.csv")
# The polls only (the rows of the pollster "Election 2012-1" are the results),
# averaged over the last seven days of each state
elect2012 <- election.2012 %>%
  filter(!grepl("^Election", Pollster)) %>%
  group_by(state) %>%
  filter(Day > max(Day) - 7) %>%
  dplyr::summarise(R.pct = mean(GOP), O.pct = mean(Dem), EV = mean(EV)) %>%
  as.data.frame()

# [tbl-state-polls]
knitr::kable(elect2012[c(1:5, 42:46), ], row.names = FALSE,
             col.names = c("State", "Romney (%)", "Obama (%)", "Electoral votes"))

set.seed(66) # Lemieux
rdirichlet <- function(n, alpha) {
  g <- matrix(rgamma(n * length(alpha), alpha),
              ncol = length(alpha), byrow = TRUE)
  g / rowSums(g)
}
prob.Obama <- function(mydata) {
  p <- rdirichlet(1000, 500 * c(mydata$R.pct, mydata$O.pct, 100 - mydata$R.pct -
    mydata$O.pct) / 100 + 1)
  mean(p[, 2] > p[, 1])
}
win.probs <- data.frame(state = elect2012$state)
win.probs$Obama <- sapply(1:nrow(elect2012),
                          function(i) prob.Obama(elect2012[i, ]))

win.probs$EV <- elect2012$EV
# The five states without a poll go to the winner of 2008
unpolled <- data.frame(
  state = c("Alaska", "Delaware", "Kansas", "Mississippi", "Wyoming"),
  Obama = c(0, 1, 0, 0, 0), EV = c(3, 3, 6, 6, 3)
)
win.probs <- rbind(win.probs, unpolled)
win.probs$Romney <- 1 - win.probs$Obama
win.probs <- win.probs[order(win.probs$EV, win.probs$state), ]
rownames(win.probs) <- win.probs$state

# [fig-obama-states]
library(usmap)
plot_usmap(data = win.probs, values = "Obama") +
  scale_fill_gradient(low = "white", high = book_colors[4], name = "Obama Win Probability", label = scales::comma) + theme(legend.position = "right") + coord_sf(expand = FALSE)

set.seed(87) # Crosby
sim.election <- function(win.probs) {
  winner <- rbinom(nrow(win.probs), 1, win.probs$Obama)
  sum(win.probs$EV * winner)
}

sim.EV <- replicate(10000, sim.election(win.probs))
oprob <- sum(sim.EV >= 270) / length(sim.EV)
oprob

# [fig-election-ev]
hist(sim.EV, breaks = seq(min(sim.EV) - 2.5, max(sim.EV) + 5, by = 5), col = 3,
     border = "white", main = "", xlab = "Electoral votes for Obama",
     ylab = "Simulated elections", ylim = c(0, 1.2 * max(table(cut(sim.EV,
       seq(min(sim.EV) - 2.5, max(sim.EV) + 5, by = 5))))))
abline(v = c(270, 332), lty = c(1, 2), lwd = 2)
text(c(270, 332), par("usr")[4], c("270 to win", "Actual: 332"), pos = 2, cex = 0.7, xpd = NA,
     offset = 0.3)

# ---- Bayes Home Diagnostics ------------------------------------------------

# [fig-alarm]
prior <- seq(0, 0.01, length.out = 200)
post <- prior / (prior + 0.001 * (1 - prior))
plot(prior, post, type = "l", lwd = 2, xlab = expression("Prior probability of burglary" ~ P(b)),
     ylab = expression("Posterior" ~ P(b ~ "|" ~ a)))
pts <- c(0.0002, 0.001)
val <- pts / (pts + 0.001 * (1 - pts))
points(pts, val, pch = 19)
text(pts, val, c("P(b) = 0.0002: 1/6", "P(b) = 0.001: 0.50"), pos = 4, cex = 0.7)
