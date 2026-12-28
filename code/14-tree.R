# Code of chapter: Tree Models
# Every R chunk of the chapter in book order, including the ones the book does not print. Chunks the book does not run are commented out.
# Run from the book folder: Rscript code/14-tree.R. Data are read from the data folder. Figures go to the graphics device (Rplots.pdf under Rscript).
# Packages: MASS, gbm, ggplot2, knitr, lattice, randomForest, rpart, rpart.plot, tree

source("code/common.R")

# ---- Tree Models -----------------------------------------------------------

library(ggplot2)
data(diamonds)
head(diamonds[, c("carat", "cut", "clarity", "price")])

# [fig-price-carat]
ggplot(diamonds, aes(x = carat, y = price, color = clarity)) +
  geom_point(size = 0.3) +
  scale_colour_grey(start = 0.8, end = 0) +
  labs(x = "Carat", y = "Price (US dollars)")
# Create log-transformed price for better linear relationships
diamonds <- diamonds %>%
  mutate(
    log_price = log(price),
    log_carat = log(carat)
  )

# Examine the linearized relationship
ggplot(diamonds, aes(x = log_carat, y = log_price)) +
  geom_point(alpha = 0.05, color = "grey40", size = 0.6) +
  geom_smooth(method = "lm", color = "black", linewidth = 0.8) +
  labs(x = "Log carat", y = "Log price")

# use density plot to compare price for different clarity levels
ggplot(diamonds, aes(x = price)) +
  geom_density() +
  facet_wrap(~ clarity) +
  scale_x_continuous(breaks = c(0, 5000, 10000, 15000), labels = c("0", "5k", "10k", "15k")) +
  labs(x = "Price (US dollars)", y = "Density")

library(rpart)
library(rpart.plot)
tree_model <- rpart(price ~ carat + clarity, data = diamonds)
# node means in full, with thousands separators (the default prints 12e+3)
plain <- function(x, labs, digits, varlen) {
  value <- format(round(x$frame$yval), big.mark = ",", trim = TRUE)
  paste0(value, sub("^[^\n]*", "", labs))
}
rpart.plot(tree_model, node.fun = plain)

ggplot(diamonds, aes(x = carat, y = clarity, colour = price)) +
  geom_point(size = 0.3, position = position_jitter(width = 0, height = 0.3, seed = 1)) +
  scale_colour_gradient(low = "grey80", high = "black") +
  labs(x = "Carat", y = "Clarity", colour = "Price (US dollars)") +
  theme(legend.position = "top", legend.title = element_text(size = 8), legend.key.width = unit(28, "pt"))

# Plot the rectangle areas that represent the regions of the tree
pred_data <- expand.grid(
  carat = seq(min(diamonds$carat), max(diamonds$carat), length.out = 500),
  clarity = unique(diamonds$clarity)
)

pred_data$pred_price <- predict(tree_model, pred_data)

# one label in the middle of each region
regions <- pred_data %>%
  filter(carat <= 3) %>%
  group_by(pred_price) %>%
  summarise(carat = mean(range(carat)), clarity = mean(range(as.integer(clarity))))

# Plot regions
ggplot(pred_data, aes(x = carat, y = clarity)) +
  geom_raster(aes(fill = pred_price)) +
  geom_label(data = regions, aes(label = format(round(pred_price), big.mark = ",", trim = TRUE)),
    size = 2.6, linewidth = 0, label.padding = unit(1.5, "pt")) +
  scale_fill_gradient(low = "grey95", high = "grey35") +
  coord_cartesian(xlim = c(0, 3)) +
  labs(x = "Carat", y = "Clarity") +
  theme(legend.position = "none")

# ---- Example: Boston Housing Data ------------------------------------------

library(MASS)
data(Boston)
head(Boston[, c("crim", "rm", "age", "dis", "tax", "ptratio", "lstat", "medv")])

# [bostontree]
library(tree)
# mindev param controls stopping: smaller value = bigger tree
temp <- tree(medv ~ lstat, data = Boston, mindev = .0001)
length(unique(temp$where)) # first big tree size

boston.tree <- prune.tree(temp, best = 7)
length(unique(boston.tree$where)) # pruned tree size

# [fig-boston-tree-step]
plot(boston.tree, type = "uniform") # pruned tree
text(boston.tree, label = NULL, col = 4, cex = .8, adj = 1.05) # rules end left of the branch that comes down
text(boston.tree, splits = FALSE, col = 4, label = "yval", cex = .8, digits = 3)
boston.fit <- predict(boston.tree) # get training fitted values
plot(Boston$lstat, Boston$medv, cex = .5, pch = 16, col = "grey60",
  xlab = "Lower status of the population (percent)", ylab = "Median value ($1000s)") # plot data
oo <- order(Boston$lstat)
lines(Boston$lstat[oo], boston.fit[oo], lwd = 2) # step function fit
cvals <- c(9.725, 4.65, 3.325, 5.495, 16.085, 19.9) # cutpoints from tree
for (i in seq_along(cvals)) abline(v = cvals[i], col = "grey40", lty = 2, lwd = 0.8) # cutpoints

# Select specific columns by name
df2 <- Boston[, c("dis", "lstat", "medv")]

temp <- tree(medv ~ ., df2, mindev = .0001)
length(unique(temp$where)) #

boston.tree <- prune.tree(temp, best = 7)

# [fig-boston-tree-partition]
plot(boston.tree, type = "u") # plot tree and partition in x.
text(boston.tree, label = NULL, col = 4, cex = .8, adj = 1.05)
text(boston.tree, splits = FALSE, col = 4, label = "yval", cex = .8, digits = 3)
partition.tree(boston.tree)

# [fig-boston-perspective]
pv <- seq(from = .01, to = .99, by = .05)
x1q <- quantile(df2$lstat, probs = pv)
x2q <- quantile(df2$dis, probs = pv)
xx <- expand.grid(x1q, x2q) # matrix with two columns using all combinations of x1q and x2q
dfpred <- data.frame(dis = xx[, 2], lstat = xx[, 1])
lmedpred <- predict(boston.tree, dfpred)

# Create a perspective plot (3D surface)
# theta sets the viewing angle, zlim ensures the vertical axis covers the data range
persp(x2q, x1q, matrix(lmedpred, ncol = length(x2q), byrow = T),
  theta = 150, xlab = "\nDistance to employment", ylab = "\n\nLower status (%)", zlab = "\n\nMedian value ($1000s)",
  ticktype = "detailed",
  zlim = c(min(df2$medv), 1.1 * max(df2$medv))
)

# ---- Example: Classifying Diamond Quality ----------------------------------

par(mar = c(1, 1, 0.5, 1))
diamonds_class <- diamonds %>%
  mutate(is_ideal = as.factor(ifelse(cut == "Ideal", "Ideal", "Non-Ideal")))

# Fit classification tree
class_tree <- rpart(is_ideal ~ carat + price + clarity, data = diamonds_class,
  method = "class")
rpart.plot(class_tree)

# ---- Bagging ---------------------------------------------------------------

library(randomForest)
set.seed(1)
n <- nrow(Boston)
ntreev <- c(10, 500, 5000)
fmat <- matrix(0, n, 3)
for (i in 1:3) {
  rffit <- randomForest(medv ~ lstat, data = Boston, ntree = ntreev[i],
    maxnodes = 15)
  fmat[, i] <- predict(rffit)
  mse <- mean((fmat[, i] - Boston$medv)^2, na.rm = TRUE)
  cat("Mean Squared Error with", ntreev[i], "trees:", round(mse), "\n")
}

# [fig-bagging-oob]
oo <- order(Boston$lstat)
for (i in 1:3) {
  plot(Boston$lstat, Boston$medv, xlab = "Lower status (%)", ylab = "Value ($1000s)", pch = 16, cex = 0.3, col = "grey60")
  ok <- !is.na(fmat[oo, i])
  lines(Boston$lstat[oo][ok], fmat[oo, i][ok], lwd = 1)
}

# ---- Random Forest ---------------------------------------------------------

par(mfrow = c(1, 2), mar = c(2.5, 5, 0.5, 0.5), cex.axis = 0.8, cex.lab = 0.8)
set.seed(1)
rf.boston <- randomForest(medv ~ ., data = Boston, mtry = 4, importance = TRUE,
  ntree = 50)
imp <- importance(rf.boston)
xlabs <- c("Permutation importance (%IncMSE)", "Decrease in RSS (IncNodePurity)")
for (j in 1:2) dotchart(sort(imp[, j]), xlim = c(min(0, imp[, j]), max(imp[, j])),
  pch = 21, bg = 5, cex = 0.85, xlab = xlabs[j])

set.seed(1)
rf.boston <- randomForest(medv ~ ., data = Boston, mtry = 6, ntree = 50, maxnodes = 50)
yhat.rf <- predict(rf.boston, newdata = Boston)
par(mfrow = c(1, 1))
plot(Boston$lstat, Boston$medv, pch = 1, cex = 0.6, col = "grey60", xlab = "Lower status of the population (percent)", ylab = "Median value ($1000s)") # plot data
points(Boston$lstat, yhat.rf, pch = 16, cex = 0.5) # fitted values

# ---- Boosting --------------------------------------------------------------

library(gbm)
set.seed(1)
boost.boston <- gbm(medv ~ .,
  data = Boston, distribution = "gaussian",
  n.trees = 5000, interaction.depth = 4
)
yhat.boost <- predict(boost.boston, newdata = Boston, n.trees = 5000)
mean((yhat.boost - Boston$medv)^2)

knitr::kable(summary(boost.boston, plotit = FALSE), row.names = FALSE, digits = 1, col.names = c("Variable", "Relative influence"))

# [fig-boost-pdp]
lattice::trellis.par.set(fontsize = list(text = 8), plot.line = list(col = 1, lwd = 2))
plot(boost.boston, i = "rm", ylab = "Partial dependence")
plot(boost.boston, i = "lstat", ylab = "Partial dependence",
  scales = list(x = list(at = seq(0, 40, 10))))

# ---- The Problem of High Dimensions ----------------------------------------

# [fig-hd-ball]
set.seed(66)
n <- 1000
p <- 50
z <- matrix(rnorm(n * p), n, p)
y <- z / sqrt(rowSums(z^2)) * runif(n)^(1 / p)
par(mfrow = c(1, 1), pty = "s", mar = c(3, 3, 0.5, 0.5), mgp = c(1.8, 0.6, 0))
plot(y[, 1], y[, 2], cex = 0.4, col = adjustcolor("black", 0.4), xlim = c(-1, 1), ylim = c(-1, 1), xlab = expression(e[1]^T * Y), ylab = expression(e[2]^T * Y))
theta <- seq(0, 2 * pi, length.out = 200)
lines(cos(theta), sin(theta))
par(pty = "m")
