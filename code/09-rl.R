# Code of chapter: Reinforcement Learning
# Every R chunk of the chapter in book order, including the ones the book does not print. Chunks the book does not run are commented out.
# Run from the book folder: Rscript code/09-rl.R. Data are read from the data folder. Figures go to the graphics device (Rplots.pdf under Rscript).
# Data: data/secretary.csv, data/student-mdp.tab, data/student-reward.tab
# Packages: knitr, laGP

source("code/common.R")

# ---- When to End Experiments -----------------------------------------------

bandit <- function(x, n, alpha = 1, beta = 1, ndraws = 5000) {
  K <- length(x) # number of bandits
  prob <- matrix(nrow = ndraws, ncol = K)
  no <- n - x
  for (a in 1:K) { # posterior draws for each arm
    prob[, a] <- rbeta(ndraws, x[a] + alpha, no[a] + beta)
  }
  prob
}

# [tbl-bandit-draws]
x <- c(12, 20, 30)
n <- c(20, 30, 40)
set.seed(17) # Kharlamov
prob <- bandit(x, n, ndraws = 6)
rownames(prob) <- c("1", "2", "3", "4", "5", "6")
knitr::kable(prob, digits = 2, col.name = c("$\\theta_1$", "$\\theta_2$", "$\\theta_3$"), row.names = T)

# [tbl-bandit-six]
wat <- table(factor(max.col(prob), levels = 1:3)) / 6
knitr::kable(t(wat), digits = 2)

# [tbl-bandit-regret]
regret <- (apply(prob, 1, max) - prob[, 3]) / prob[, 3]
knitr::kable(t(regret), digits = 2)

# [fig-regret]
set.seed(17)
prob <- bandit(x, n, ndraws = 10000)
regret <- (apply(prob, 1, max) - prob[, 3]) / prob[, 3]
hist(regret, breaks = 10, xlab = "Regret", main = "")
abline(v = quantile(regret, 0.95), lwd = 2, lty = 2)

# [tbl-bandit-best]
wat <- table(factor(max.col(prob), levels = 1:3)) / 10000
knitr::kable(t(wat), digits = 2)

quantile(regret, 0.95)

# ---- Secretary Problem -----------------------------------------------------

# (the book does not run this chunk when it builds; it has no output in the book, and it is commented out here: remove the comment marks to run it)
# # one trial: screen the first r - 1 candidates,
# # then take the first one better than all of them
# secretary <- function(n, r) {
#   x <- sample(1:n, n)
#   best_screen <- max(x[1:(r - 1)])
#   later <- x[r:n]
#   better <- which(later > best_screen)
#   choice <- if (length(better) == 0) x[n] else later[min(better)]
#   c(best = choice == max(x), quality = choice)
# }

# (the book does not run this chunk when it builds; it has no output in the book, and it is commented out here: remove the comment marks to run it)
# set.seed(17) # Kharlamov
# nmc <- 1000
# n <- 1000
# rules <- round(n * seq(0.002, 0.8, length.out = 300))
# rules <- unique(rules[rules > 0])
# res <- sapply(rules, function(r) rowSums(replicate(nmc, secretary(n, r))))
# d <- data.frame(cnt = res[1, ], quality = res[2, ], nmc = nmc, rules = rules)
# write.csv(d, "data/secretary.csv", row.names = FALSE)

# [fig-secretary]
d <- read.csv("data/secretary.csv")
# rules[i] is the index of the first candidate that can be chosen,
# so the number screened (rejected) is rules - 1.
par(mar = c(2.5, 3.2, 0.7, 0.5))
plot(d$rules - 1, d$cnt / d$nmc,
  type = "l", lwd = 1.5, xlab = "Candidates screened",
  ylab = "Probability of\npicking the best"
)
abline(v = 1000 / exp(1), lty = 2)
plot(d$rules - 1, d$quality / 1000,
  type = "l", lwd = 1.5, xlab = "Candidates screened",
  ylab = "Average quality\nof candidate"
)

# ---- Student Example -------------------------------------------------------

# [tbl-student-rewards]
# Reward function
R <- read.csv("data/student-reward.tab", header = T, sep = "\t", row.names = 1)
t(R) %>% knitr::kable()
getR <- function(s) R[s, ]

# [tbl-student-transitions]
# Read transition probability matrix
p <- read.csv("data/student-mdp.tab",
  header = T, sep = "\t", row.names = 1, check.names = FALSE
)
# Blank the exact zeros only. Do not gsub("0"), which would also eat the
# digit inside 0.9, 0.1 and 0.8 and leave ".9", ".1", ".8" in the table.
disp <- as.data.frame(lapply(p, function(x) ifelse(x == 0, "", as.character(x))),
  check.names = FALSE, row.names = rownames(p)
)
knitr::kable(disp, align = "r")

# [tbl-student-row-sums]
p <- as.matrix(p)
rowSums(p) %>%
  t() %>%
  knitr::kable()

set.seed(17)
# Sample column s' using probabilities in row s
jump <- function(s) sample(rownames(p), 1, prob = p[s, ])
# Function to generate a trajectory
tr <- function(s, m) {
  traj <- c(s)
  for (i in 1:m) {
    traj <- c(traj, jump(traj[i]))
  }
  return(traj)
}

# [tbl-student-trajectories]
traj <- t(replicate(6, tr("Pub", 5)))
knitr::kable(traj, col.names = paste("Step", 0:5))

# [tbl-student-returns]
trajR <- apply(traj, 1:2, getR)
disc <- 0.5^(0:5)
trajR %*% disc %>%
  t() %>%
  knitr::kable(col.names = paste("Run", 1:6))

# [fig-pub-value]
# Value function of a trajectory
value <- function(s, m, gamma = 0.5) {
  traj <- tr(s, m)
  disc <- gamma^(0:m)
  return(sum(sapply(traj, getR) * disc))
}
vpub <- replicate(1000, value("Pub", 6))
hist(vpub, main = "", xlab = "Discounted reward")
mean(vpub)

# [tbl-student-values]
gamma <- 0.5
V <- solve(diag(nrow(p)) - gamma * p, R[rownames(p), ])
names(V) <- rownames(p)
knitr::kable(t(V), digits = 2)

# ---- MDP for Forest Management ---------------------------------------------

fire <- 0.01
P_forest <- array(0, c(4, 4, 2))
# Wait: the forest grows a year older
P_forest[cbind(1:4, c(2, 3, 4, 4), 1)] <- 1 - fire
# a fire sends it back to state 1
P_forest[, 1, 1] <- P_forest[, 1, 1] + fire
P_forest[, 1, 2] <- 1
R_forest <- cbind(Wait = c(0, 0, 0, 10), Cut = c(0, 1, 1, 1))

value_iteration <- function(P, R, gamma, tol = 1e-10) {
  V <- rep(0, nrow(R))
  repeat {
    Q <- sapply(1:ncol(R), function(a) R[, a] + gamma * P[, , a] %*% V)
    V_new <- apply(Q, 1, max)
    if (max(abs(V_new - V)) < tol) break
    V <- V_new
  }
  list(V = V_new, policy = max.col(Q, ties.method = "first"))
}
vi <- value_iteration(P_forest, R_forest, gamma = 0.9)
cat("Optimal policy:", vi$policy, "\nValues:", sprintf("%.1f", vi$V), "\n")

# ---- The Forest Without Its Transition Matrix ------------------------------

# [forest-gradient]
reinforce <- function(episodes, baseline = TRUE, rate = 0.1, gamma = 0.9) {
  theta <- V <- rep(0, 4)
  path <- matrix(0.5, episodes + 1, 4)
  dimnames(path) <- list(episodes = 0:episodes, state = 1:4)
  s <- a <- r <- numeric(50)
  for (k in 1:episodes) {
    wait <- path[k, ]
    now <- 1
    for (t in 1:50) {
      s[t] <- now
      a[t] <- rbinom(1, 1, wait[now])  # 1 is Wait, 0 is Cut
      r[t] <- R_forest[now, 2 - a[t]]
      now <- sample(4, 1, prob = P_forest[now, , 2 - a[t]])
    }
    G <- r
    for (t in 49:1) G[t] <- r[t] + gamma * G[t + 1]
    step <- rate * gamma^(0:49) * (G - baseline * V[s]) * (a - wait[s])
    for (t in 1:50) theta[s[t]] <- theta[s[t]] + step[t]
    for (t in 50:1) V[s[t]] <- V[s[t]] + 0.1 * (G[t] - V[s[t]])
    path[k + 1, ] <- plogis(theta)
  }
  path
}

# [forest-gradient-run]
set.seed(1)
round(reinforce(100)[c("0", "5", "10", "20", "100"), ], 2)

# [forest-gradient-figure-code]
# (the book does not run this chunk when it builds; its output is kept in results/09-rl/fig-forest-gradient-*)
policy_values <- function(wait) {
  P <- wait * P_forest[, , 1] + (1 - wait) * P_forest[, , 2]
  r <- wait * R_forest[, 1] + (1 - wait) * R_forest[, 2]
  solve(diag(4) - 0.9 * P, r)
}
young <- function(path) apply(path, 1, function(wait) policy_values(wait)[1])
set.seed(2)
with_V <- replicate(100, young(reinforce(100)))
without_V <- replicate(100, young(reinforce(100, baseline = FALSE)))
band <- function(x, col) {
  q <- apply(x, 1, quantile, c(0.1, 0.9))
  polygon(c(0:100, 100:0), c(q[1, ], rev(q[2, ])), col = adjustcolor(col, 0.25), border = NA)
}
plot(c(0, 100), c(0, 75), type = "n", xlab = "Episodes", ylab = "Value in state 1")
band(without_V, 2)
band(with_V, 1)
lines(0:100, rowMeans(without_V), col = 2, lty = 2, lwd = 1.5)
lines(0:100, rowMeans(with_V), lwd = 1.5)
abline(h = vi$V[1], lty = 3)
legend("bottomright", c("with baseline", "without baseline", "value iteration"),
  col = c(1, 2, 1), lty = 1:3, lwd = c(1.5, 1.5, 1)
)

# [forest-gradient-variance-code]
# (the book does not run this chunk when it builds; it has no output in the book, and it is commented out here: remove the comment marks to run it)
# # Variance of the gradient estimate with and without the baseline, for a policy that waits with probability 0.9
# estimates <- function(wait, V) {
#   s <- a <- r <- numeric(50)
#   now <- 1
#   for (t in 1:50) {
#     s[t] <- now
#     a[t] <- rbinom(1, 1, wait[now])
#     r[t] <- R_forest[now, 2 - a[t]]
#     now <- sample(4, 1, prob = P_forest[now, , 2 - a[t]])
#   }
#   G <- r
#   for (t in 49:1) G[t] <- r[t] + 0.9 * G[t + 1]
#   gradient <- function(b) sapply(1:4, function(j) sum((0.9^(0:49) * (G - b) * (a - wait[s]))[s == j]))
#   c(gradient(0), gradient(V[s]))
# }
# wait <- rep(0.9, 4)
# set.seed(3)
# g <- replicate(20000, estimates(wait, policy_values(wait)))
# rowMeans(g)  # the first four without, the last four with the baseline: the same means
# sum(apply(g[1:4, ], 1, var)) / sum(apply(g[5:8, ], 1, var))

# ---- Bayesian Optimization -------------------------------------------------

# p must be the predGP output on the grid the caller will index into.
acq <- function(p, fstar) {
  d <- fstar - p$mean
  s <- sqrt(diag(p$Sigma))
  return(s * dnorm(d / s) + d * pnorm(d / s))
}

# ---- Taxi Fleet Optimisation -----------------------------------------------

# [plotgp]
plotgp <- function(x, y, XX, p) {
  q1 <- p$mean + qt(0.05, p$df) * sqrt(diag(p$Sigma))
  q2 <- p$mean + qt(0.95, p$df) * sqrt(diag(p$Sigma))
  q3 <- p$mean
  ggplot() +
    geom_ribbon(aes(x = XX, ymin = q1, ymax = q2), fill = "grey80") +
    geom_line(aes(x = XX, y = q3), linewidth = 0.7) +
    geom_point(aes(x = x, y = y), shape = 21, size = 2,
               fill = ifelse(length(y) > 3 & seq_along(y) == length(y), "black", "white")) +
    scale_x_continuous(breaks = seq(0, 100, 20)) +
    coord_cartesian(ylim = c(-14, 5)) +
    labs(x = "Number of taxis", y = "Negative profit")
}

# [fig-inittaxi]
library(laGP)
x <- matrix(c(10, 90, 30), ncol = 1)
xx <- seq(1, 100, length = 500)
XX <- matrix(xx, ncol = ncol(x))
profit <- -c(3.1, 3.6, 6.6)
gp <- newGP(x, profit, 1000, 1e-6, dK = TRUE)
p <- predGP(gp, XX)
plotgp(x, profit, XX, p)

# [fig-bo-steps]
nextsample <- function() {
  ei <- acq(p, min(profit))
  plot(xx, ei, type = "l", lwd = 2, xlab = "Number of taxis", ylab = "EI")
  abline(v = xx[which.max(ei)], lty = 2)
  xnext <- as.integer(xx[which.max(ei)])
  return(xnext)
}
updgp <- function(xnext, f) {
  profit <<- c(profit, f)
  x <<- rbind(x, xnext)
  gp <<- newGP(x, profit, 1000, 1e-6, dK = TRUE)
  p <<- predGP(gp, XX)
  plotgp(x, profit, XX, p)
}
invisible(nextsample()) # suggests 48; simulator was run at 44
updgp(44, -8.4)
invisible(nextsample()) # suggests 58; simulator was run at 57
updgp(57, -7.1)
invisible(nextsample()) # suggests 45
updgp(45, -8.5)
invisible(nextsample()) # suggests 100
updgp(100, -3.3)

# [fig-stopbayes]
nextsample()
