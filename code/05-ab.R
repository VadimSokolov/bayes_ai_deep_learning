# Code of chapter: A/B Testing
# Every R chunk of the chapter in book order, including the ones the book does not print. Chunks the book does not run are commented out.
# Run from the book folder: Rscript code/05-ab.R. Data are read from the data folder. Figures go to the graphics device (Rplots.pdf under Rscript).
# Data: data/PNAS_data_2011.csv, data/cancer-diet.csv
# Packages: broom, dplyr, knitr

source("code/common.R")

# ----  ----------------------------------------------------------------------

# [prop-test-table]
fmt_prop_test <- function(test_result) {
  r <- broom::tidy(test_result)
  out <- data.frame(Estimate = format(signif(if ("estimate" %in% names(r)) r$estimate else NA, 2)), r$statistic, r$p.value, r$parameter,
    format(signif(r$conf.low, 2), scientific = FALSE), format(signif(r$conf.high, 2)))
  out[[2]] <- sprintf("%.2f", r$statistic)
  out[[3]] <- if (r$p.value < 0.001) "< 0.001" else sprintf("%.3f", r$p.value)
  names(out) <- c("Estimate", "Chi-squared", "p-value", "df", "Lower", "Upper")
  if (!"estimate" %in% names(r)) out$Estimate <- NULL
  kable(out, row.names = FALSE, align = "r")
}

# ---- Pyx Trial -------------------------------------------------------------

# [mi-vote-sim]
set.seed(17) # Kharlamov
allcoins <- runif(1000000, 4.95, 5.05)

survey_sample <- sample(allcoins, size = 100, replace = FALSE)
xbar <- mean(survey_sample)

survey_sample <- sample(allcoins, size = 100, replace = FALSE)
xbar <- mean(survey_sample)

# [fig-mi-vote]
prep <- replicate(2000, mean(sample(allcoins, size = 100, replace = FALSE)))
hist(prep, breaks = 30, freq = F, main = "", xlab = "Sample mean weight (grams)",
  col = "lightblue")
p <- seq(4.9, 5.1, length.out = 500)
lines(p, dnorm(p, mean(prep), sd(prep)), col = 2, lwd = 2)

sd(prep)
sd(allcoins)

sd(prep)
sd(allcoins) / sqrt(100)

# ---- Central Limit Theorem -------------------------------------------------

# [fig-galton]
set.seed(1889)
n <- 1000
rows <- 12
steps <- matrix(rbinom(n * rows, 1, 0.5), n, rows)
bin <- rowSums(steps)
hist(bin, breaks = seq(-0.5, rows + 0.5), main = "", col = "gray80",
     xlab = "Bin (number of right steps)", ylab = "Number of balls",
     ylim = c(0, 250))
curve(n * dnorm(x, rows / 2, sqrt(rows / 4)), add = TRUE, lwd = 2)

# ---- Confidence Intervals --------------------------------------------------

0.76 + c(-1.96, 1.96) * sqrt(0.0073)

# ---- Mythbusters Example ---------------------------------------------------

# [fig-sample-proportions]
set.seed(1)
a <- replicate(2000, mean(rbinom(100, 1, 0.3)))
plot(density(a), main = "", xlab = "Sample proportion", lwd = 2)
se <- sqrt(0.3 * (1 - 0.3) / 100) #  0.046
x <- seq(0, 0.5, length.out = 300)
lines(x, dnorm(x, mean = 0.3, sd = se), col = 2, lwd = 2, lty = 2)
legend("topright", c("simulated", "normal approximation"), col = 1:2, lwd = 2,
  lty = 1:2)

1 - pnorm(0.044, 0, sqrt(0.0179))

# ---- Coke vs Pepsi ---------------------------------------------------------

# [tbl-coke-test]
prop.test(56, 100, alternative = "greater", conf.level = 0.95) %>% fmt_prop_test()

# ---- Avonex ----------------------------------------------------------------

# [tbl-avonex-test]
prop.test(45, 75, 0.95, alternative = "less") %>% fmt_prop_test()

# ---- Pfizer ----------------------------------------------------------------

# [tbl-pfizer-test]
prop.test(x = c(77, 11), n = c(6000000, 1500000), alternative = "greater",
  conf.level = .95) %>%
  fmt_prop_test()

# ---- Lord Rayleigh's Argon Discovery ---------------------------------------

air <- c(2.31017, 2.30986, 2.31010, 2.31001, 2.31024, 2.31010, 2.31028, NA) # Missing data point
decomp <- c(2.30143, 2.29890, 2.29816, 2.30182, 2.29869, 2.29940, 2.29849, 2.29889)
d <- data.frame("Air" = air, "Chemical Decomposition" = decomp, check.names = FALSE)
d[] <- lapply(d, function(x) ifelse(is.na(x), "", sprintf("%.5f", x)))
knitr::kable(d, booktabs = TRUE, align = "r")

# [fig-argon]
stripchart(list(air, decomp), vertical = TRUE, method = "jitter", pch = c(16, 1), group.names = c("Air", "Chemical"), ylab = "Weight of the gas (g)", xlim = c(0.5, 2.5))

# [argon-code]
# \ echo: true
print(t.test(air, decomp, var.equal = T), digits = 6)

# ---- SimCity ---------------------------------------------------------------

site1 <- c(.40, 500) # pink
site2 <- c(.30, 550) # black
abtestfunc <- function(ad1, ad2) {
  d <- ad1[1] - ad2[1]
  se <- sqrt(ad1[1] * (1 - ad1[1]) / ad1[2] + ad2[1] * (1 - ad2[1]) / ad2[2])
  p <- (ad1[1] * ad1[2] + ad2[1] * ad2[2]) / (ad1[2] + ad2[2])
  z <- d / sqrt(p * (1 - p) * (1 / ad1[2] + 1 / ad2[2]))
  round(c(diff = d, lower = d - 1.96 * se, upper = d + 1.96 * se, z = z), 3)
}
abtestfunc(site1, site2)

# ---- Mythbusters -----------------------------------------------------------

# [fig-yawn-densities]
p <- seq(0.0, 0.6, length.out = 200)
plot(p, dnorm(p, 0.25, sqrt(0.188 / 16)), type = "l", lwd = 2,
  xlab = "Proportion of yawners", ylab = "Density", ylim = c(0, 5.5))
lines(p, dnorm(p, 0.294, sqrt(0.208 / 34)), col = 2, lwd = 2, lty = 2)
legend("topright", c("control", "experiment"), col = 1:2, lwd = 2, lty = 1:2)

0.044 + c(-1.96, 1.96) * sqrt(0.0179)

# ---- Search Algorithm ------------------------------------------------------

# [tbl-algo-intervals]
p1 <- 1755 / 2500
p2 <- 1828 / 2500
Algo1 <- round(p1 + c(-1.96, 1.96) * sqrt(p1 * (1 - p1) / 2500), 3)
Algo2 <- round(p2 + c(-1.96, 1.96) * sqrt(p2 * (1 - p2) / 2500), 3)
kable(rbind(Algo1, Algo2), digits = 3, col.names = c("Lower", "Upper"))

ci_diff <- p1 - p2 + c(-1.96, 1.96) * sqrt(p1 * (1 - p1) / 2500 + p2 * (1 - p2) / 2500)
print(ci_diff, digits = 5)

# ---- Multiple Testing ------------------------------------------------------

# [fig-fwer]
plot(1:100, 1 - (1 - 0.05)^{
  1:100
}, type = "l", ylab = "P(at least one false positive)", xlab = "Number of tests", lwd = 2)

# [tbl-diet-tests]
d <- read.csv("data/cancer-diet.csv")
knitr::kable(d[1:7, ], booktabs = TRUE, digits = 3,
             col.names = c("Label", "$p$-value", "Rank", "Critical value"))

# ---- Russian Election Fraud: A Field Experiment ----------------------------

# [fig-russianfraud]
d <- read.csv("data/PNAS_data_2011.csv")

obs_density <- function(share, xname) {
  ggplot(d, aes(x = {{ share }}, linetype = factor(all_observers), colour = factor(all_observers))) +
    geom_line(stat = "density", linewidth = 0.7) +
    scale_linetype_manual(values = c("22", "solid"), labels = c("Without observers", "With observers")) +
    scale_colour_manual(values = c("grey50", "black"), labels = c("Without observers", "With observers")) +
    labs(x = xname, y = "Density") +
    theme(legend.position = "none")
}
obs_density(er_share, "Share of votes")
obs_density(turnout_share, "Turnout")
obs_density(apple_share, "Share of votes")
obs_density(sr_share, "Share of votes")
obs_density(ldpr_share, "Share of votes")
obs_density(com_share, "Share of votes")

# [fig-russianfraud2]
dl <- d %>% dplyr::select(ends_with("_share"), all_observers, uik)
dl <- dl %>% pivot_longer(cols = c(er_share, apple_share, turnout_share, sr_share, ldpr_share, com_share), names_to = "party", values_to = "share")
df2 <- dl %>%
  group_by(party, all_observers) %>%
  dplyr::summarise(mu = mean(share), sd = sd(share) / sqrt(dplyr::n()))
ggplot(df2, aes(x = mu, y = party, shape = factor(all_observers))) +
  geom_errorbar(aes(xmin = mu - 2.58 * sd, xmax = mu + 2.58 * sd), width = 0.3, orientation = "y", position = position_dodge(0.6)) +
  geom_point(size = 1.8, position = position_dodge(0.6)) +
  scale_shape_manual(values = c(1, 16), labels = c("Without observers", "With observers")) +
  scale_y_discrete(labels = c("Yabloko", "Communist", "United Russia", "LDPR", "Just Russia", "Turnout")) +
  labs(x = "Mean share", y = NULL) +
  theme(legend.position = "top")
