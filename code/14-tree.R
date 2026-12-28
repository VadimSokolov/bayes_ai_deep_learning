# Code of chapter: Tree Models
# Every R chunk of the chapter in book order, including the ones the book does not print. Chunks the book does not run are commented out.
# Run from the book folder: Rscript code/14-tree.R. Data are read from the data folder. Figures go to the graphics device (Rplots.pdf under Rscript).
# Packages: MASS, dbarts, gbm, ggplot2, randomForest, rpart, rpart.plot, tree

source("code/common.R")

# ---- A First Tree: Diamond Prices ------------------------------------------

# [tbl-diamonds-rows]
library(ggplot2)
data(diamonds)
head(diamonds[, c("carat", "cut", "clarity", "depth", "table", "price")])

# [fig-price-carat]
ggplot(diamonds, aes(x = carat, y = price, color = clarity)) +
  geom_point(size = 0.3) +
  scale_colour_grey(start = 0.8, end = 0) +
  labs(x = "Carat", y = "Price (US dollars)") +
  guides(colour = guide_legend(override.aes = list(size = 1.2))) +
  theme(legend.position = "inside", legend.position.inside = c(0.88, 0.36), legend.text = element_text(size = 6), legend.key.size = unit(7, "pt"))
ggplot(diamonds, aes(x = log(carat), y = log(price))) +
  geom_point(alpha = 0.05, color = "grey40", size = 0.6) +
  geom_smooth(method = "lm", color = "black", linewidth = 0.8) +
  labs(x = "Log carat", y = "Log price")

near_one <- subset(diamonds, carat >= 0.95 & carat <= 1.05)
med_all <- tapply(diamonds$price, diamonds$clarity, median)
med_one <- round(tapply(near_one$price, near_one$clarity, median))

# [fig-diamond-clarity]
for (d in list(diamonds, near_one)) print(
  ggplot(d, aes(x = clarity, y = price)) +
    geom_boxplot(outlier.shape = NA, fill = "grey90", linewidth = 0.3, width = 0.6) +
    coord_cartesian(ylim = c(0, 17000)) +
    labs(x = "Clarity", y = "Price (US dollars)") +
    theme(axis.text.x = element_text(size = 6)))

# [fig-diamond-tree]
library(rpart)
library(rpart.plot)
tree_model <- rpart(price ~ carat + clarity, data = diamonds)
rpart.plot(tree_model, digits = -3, box.palette = "Grays")

# [fig-diamond-regions]
ggplot(diamonds, aes(x = carat, y = clarity, colour = price)) +
  geom_point(size = 0.1, position = position_jitter(width = 0, height = 0.3, seed = 1)) +
  scale_colour_gradient(low = "grey88", high = "black") +
  coord_cartesian(xlim = c(0, 3)) +
  labs(x = "Carat", y = "Clarity") +
  theme(legend.position = "none")
pred_data <- expand.grid(carat = seq(0.2, 3, length.out = 500), clarity = unique(diamonds$clarity))
pred_data$pred_price <- predict(tree_model, pred_data)
regions <- pred_data %>%
  group_by(pred_price) %>%
  summarise(carat = mean(range(carat)), clarity = mean(range(as.integer(clarity))))
ggplot(pred_data, aes(x = carat, y = clarity)) +
  geom_raster(aes(fill = pred_price)) +
  geom_label(data = regions, aes(label = format(round(pred_price), big.mark = ",", trim = TRUE)),
    size = 1.9, linewidth = 0, label.padding = unit(1, "pt")) +
  scale_fill_gradient(low = "grey95", high = "grey35") +
  coord_cartesian(xlim = c(0, 3)) +
  labs(x = "Carat", y = "Clarity") +
  theme(legend.position = "none")

# ---- Example: Boston Housing Data ------------------------------------------

# [tbl-boston-rows]
library(MASS)
data(Boston)
head(Boston[, c("crim", "rm", "age", "dis", "tax", "ptratio", "lstat", "medv")])

# [bostontree]
library(tree)
# mindev param controls stopping: smaller value = bigger tree
temp <- tree(medv ~ lstat, data = Boston, mindev = .0001)
length(unique(temp$where)) # first big tree size

cv_prune <- function(formula, data, folds = 10) {
  path <- prune.tree(tree(formula, data = data, mindev = .0001))
  fold <- sample(rep(1:folds, length.out = nrow(data)))
  sse <- sapply(1:folds, function(j) {
    big <- tree(formula, data = data[fold != j, ], mindev = .0001)
    prune.tree(big, k = path$k, newdata = data[fold == j, ])$dev
  })
  data.frame(alpha = path$k, leaves = path$size, mse = rowSums(sse) / nrow(data))
}
set.seed(1)
cv <- cv_prune(medv ~ lstat, Boston)

# [fig-boston-cv]
plot(cv$leaves, cv$mse, type = "o", pch = 16, cex = 0.6, log = "xy", ylim = c(28, 90),
  xlab = "Number of leaves (log scale)", ylab = "Error (log scale)", axes = FALSE)
axis(1, at = c(1, 2, 3, 5, 7, 10, 20, 40, 73))
axis(2, at = c(30, 40, 60, 80))
abline(v = 7, col = "grey50", lty = 2, lwd = 0.8)

at <- function(k) sprintf("%.1f", cv$mse[cv$leaves == k])
best <- cv$leaves[which.min(cv$mse)]

boston.tree <- prune.tree(temp, best = 7)
length(unique(boston.tree$where)) # pruned tree size

# [fig-boston-tree-step]
draw_tree <- function(tr) {
  on_dis <- tr$frame$var == "dis"
  tr$frame$splits[on_dis, ] <- sub("[0-9.]+", "%.1f", tr$frame$splits[on_dis, ]) |>
    sprintf(as.numeric(gsub("[<>]", "", tr$frame$splits[on_dis, ])))
  par(mar = c(0.9, 1.6, 0.8, 0))
  plot(tr, type = "uniform")
  text(tr, label = NULL, cex = .56, adj = 1.05, xpd = NA) # rules end left of the branch that comes down
  text(tr, splits = FALSE, label = "yval", cex = .65, digits = 2, xpd = NA)
}
draw_tree(boston.tree)
book_par()
boston.fit <- predict(boston.tree) # get training fitted values
plot(Boston$lstat, Boston$medv, cex = .3, pch = 16, col = "grey60",
  xlab = "Lower status of the population (percent)", ylab = "Median value ($1000s)")
oo <- order(Boston$lstat)
lines(Boston$lstat[oo], boston.fit[oo], lwd = 2)
cvals <- c(9.725, 4.65, 3.325, 5.495, 16.085, 19.9) # cutpoints from tree
for (i in seq_along(cvals)) abline(v = cvals[i], col = "grey40", lty = 2, lwd = 0.8)

df2 <- Boston[, c("dis", "lstat", "medv")]
temp <- tree(medv ~ ., df2, mindev = .0001)
boston.tree <- prune.tree(temp, best = 7)

# [fig-boston-tree-partition]
draw_tree(boston.tree)
book_par()
plot(NULL, xlim = c(0, 38), ylim = c(0, 12.2), xaxs = "i", yaxs = "i",
  xlab = "Lower status of the population (percent)", ylab = "Distance to employment")
partition.tree(boston.tree, ordvars = c("lstat", "dis"), add = TRUE, cex = 0.6)

# [fig-boston-perspective]
pv <- seq(from = .01, to = .99, by = .05)
x1q <- quantile(df2$lstat, probs = pv)
x2q <- quantile(df2$dis, probs = pv)
xx <- expand.grid(x1q, x2q) # all combinations of x1q and x2q
lmedpred <- predict(boston.tree, data.frame(dis = xx[, 2], lstat = xx[, 1]))
op <- par(mar = c(1.6, 1, 0, 0), xpd = NA)
persp(x2q, x1q, matrix(lmedpred, ncol = length(x2q), byrow = TRUE),
  theta = 150, xlab = "\nDistance to employment", ylab = "\nLower status (%)", zlab = "\nMedian value ($1000s)",
  ticktype = "detailed", cex.axis = 0.55, cex.lab = 0.65,
  zlim = c(min(df2$medv), 1.1 * max(df2$medv)))
par(op)

# ---- Example: What Makes an Ideal Cut? -------------------------------------

diamonds_class <- diamonds %>%
  mutate(is_ideal = as.factor(ifelse(cut == "Ideal", "Ideal", "Non-Ideal")))

weak_tree <- rpart(is_ideal ~ carat + price + clarity, data = diamonds_class, method = "class")
accuracy <- function(tr) mean(predict(tr, type = "class") == diamonds_class$is_ideal)

class_tree <- rpart(is_ideal ~ depth + table + carat + price + clarity,
  data = diamonds_class, method = "class")
mean(predict(class_tree, type = "class") == diamonds_class$is_ideal)

# [fig-ideal-tree]
par(mar = c(0, 0, 0, 0))
rpart.plot(class_tree, box.palette = "-Grays", 
  split.fun = function(x, labs, digits, varlen, faclen) sub("< 57$", "< 57.05", sub("< 63$", "< 62.85", labs)))
ggplot(diamonds_class, aes(x = table, y = depth)) +
  stat_summary_2d(aes(z = as.numeric(is_ideal == "Ideal")), fun = mean, binwidth = c(1, 0.5)) +
  scale_fill_gradient(low = "grey95", high = "black", limits = c(0, 1)) +
  annotate("segment", x = c(57.05, 51), xend = c(57.05, 57.05), y = c(56.5, 62.85), yend = c(67.5, 62.85), linewidth = 0.6) +
  coord_cartesian(xlim = c(51, 66), ylim = c(56.5, 67.5), expand = FALSE) +
  scale_y_continuous(breaks = seq(58, 66, 2)) +
  labs(x = "Table (%)", y = "Depth (%)") +
  theme(legend.position = "none")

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

set.seed(1)
rf.boston <- randomForest(medv ~ ., data = Boston, mtry = 4, importance = TRUE,
  ntree = 500)
imp <- importance(rf.boston)

# [fig-rf-importance]
dots <- function(v, left = 3) {
  v <- sort(v)
  par(mar = c(2, left, 0.2, 0.6), mgp = c(1.3, 0.3, 0))
  plot(v, seq_along(v), pch = 16, cex = 0.8, xlim = c(0, max(v)), xlab = "", ylab = "", yaxt = "n")
  abline(h = seq_along(v), col = "grey85", lty = 3)
  points(v, seq_along(v), pch = 16, cex = 0.8)
  axis(2, at = seq_along(v), labels = names(v), las = 1, tick = FALSE, cex.axis = 0.6)
}
for (j in 1:2) dots(imp[, j])

# ---- Boosting --------------------------------------------------------------

library(gbm)
set.seed(1)
boost.boston <- gbm(medv ~ ., data = Boston, distribution = "gaussian",
  n.trees = 500, interaction.depth = 4)
yhat.boost <- predict(boost.boston, newdata = Boston, n.trees = 500)
mean((yhat.boost - Boston$medv)^2)

# [fig-boost-pdp]
infl <- summary(boost.boston, plotit = FALSE)
dots(setNames(infl$rel.inf, infl$var), left = 2.3)
book_par()
for (v in c("rm", "lstat")) {
  pd <- plot(boost.boston, i = v, return.grid = TRUE)
  plot(pd[[v]], pd$y, type = "l", lwd = 1.5, xlab = c(rm = "Rooms", lstat = "Lower status (%)")[v], ylab = "Partial dependence")
}

# ---- Comparing the Methods -------------------------------------------------

B <- 1000
g <- unique(round(exp(seq(0, log(B), length.out = 60))))
methods <- c("Bagging", "Random Forest", "Boosting 0.1", "Boosting 0.01")
set.seed(1)
fold <- sample(rep(1:10, length.out = n))
sqerr <- array(NA, c(n, length(g), 4), dimnames = list(NULL, g, methods))
single <- numeric(n)
leaves <- numeric(10)
for (k in 1:10) {
  i <- which(fold == k)
  train <- Boston[-i, ]
  test <- Boston[i, ]
  for (m in methods[1:2]) {
    fit <- randomForest(medv ~ ., data = train, ntree = B, mtry = if (m == "Bagging") 13 else 4)
    each <- predict(fit, test, predict.all = TRUE)$individual
    sqerr[i, , m] <- (sapply(g, function(b) rowMeans(each[, 1:b, drop = FALSE])) - test$medv)^2
  }
  for (m in methods[3:4]) {
    fit <- gbm(medv ~ ., data = train, distribution = "gaussian", n.trees = B, interaction.depth = 4,
      shrinkage = if (m == "Boosting 0.1") 0.1 else 0.01)
    sqerr[i, , m] <- (predict(fit, test, n.trees = g) - test$medv)^2
  }
  cvk <- cv_prune(medv ~ ., train)
  leaves[k] <- cvk$leaves[which.min(cvk$mse)]
  pruned <- prune.tree(tree(medv ~ ., data = train, mindev = .0001), best = leaves[k])
  single[i] <- (predict(pruned, test) - test$medv)^2
}
cv_mse <- apply(sqerr, c(2, 3), mean)

# [fig-tree-comparison]
matplot(g, cv_mse, type = "l", log = "xy", lty = c(2, 1, 1, 3), lwd = c(1.5, 1.5, 2.5, 1.5), col = c("black", "black", "grey55", "black"),
  xlab = "Number of trees (log scale)", ylab = "Mean squared error (log scale)", ylim = c(9.5, 90))
abline(h = mean(single), col = "grey40", lwd = 0.8)
text(1000, mean(single) * 1.09, "single pruned tree", cex = 0.6, adj = 1)
legend("topright", c("Bagging", "Random Forest", expression(paste("Boosting, ", lambda, " = 0.1")), expression(paste("Boosting, ", lambda, " = 0.01"))),
  lty = c(2, 1, 1, 3), lwd = c(1.5, 1.5, 2.5, 1.5), col = c("black", "black", "grey55", "black"), seg.len = 3)

# ---- Bayesian Additive Regression Trees ------------------------------------

library(dbarts)
set.seed(1)
grid <- data.frame(lstat = seq(1.8, 37, length.out = 200))
fit <- bart(Boston["lstat"], Boston$medv, x.test = grid, verbose = FALSE)
band <- apply(fit$yhat.test, 2, quantile, c(0.025, 0.975))

# [fig-bart-lstat]
plot(Boston$lstat, Boston$medv, type = "n", xlab = "Lower status of the population (percent)", ylab = "Median value ($1000s)")
polygon(c(grid$lstat, rev(grid$lstat)), c(band[1, ], rev(band[2, ])), col = "grey80", border = NA)
points(Boston$lstat, Boston$medv, pch = 16, cex = 0.3, col = "grey55")
lines(grid$lstat, fit$yhat.test.mean, lwd = 2)
lines(Boston$lstat[oo], boston.fit[oo], lty = 2)

# ---- Nearest Neighbors in High Dimensions ----------------------------------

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
