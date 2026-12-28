# Chapter 14. Tree Models

<!-- cite:begin -->
From *Bayes, AI and Deep Learning: Foundations of Data Science* by Nick Polson and Vadim Sokolov (2026), chapter 14. Cite as Polson and Sokolov (2026), *Bayes, AI and Deep Learning: Foundations of Data Science*, edition 1, https://doi.org/10.5281/zenodo.25731493. Book page: https://vsokolov.org/books/bayes_ai_deep_learning/. Source: https://github.com/VadimSokolov/bayes_ai_deep_learning.
<!-- cite:end -->

How can nested if then rules predict a response, how can trees be combined to cut variance, and how can tree ensembles estimate causal effects from observational data? The chapter builds regression trees by greedy recursive binary splitting (CART), prunes them by cost complexity pruning with the size of the tree chosen by cross validation, and builds classification trees that split by the Gini index or cross entropy. It presents bagging, random forests and gradient boosting, with the variance of an average of correlated trees as the common idea, and compares their cross validated errors on the Boston housing data. Bayesian additive regression trees (BART) put a prior on a sum of small trees; the chapter gives the regularization priors, Bayesian backfitting MCMC and a fit with its credible band. A long section applies BART to causal inference, covering potential outcomes, ATE, ATT and CATE, SUTVA, ignorability, positivity and counterfactual posterior draws, with the Lalonde job training data compared against propensity score matching. An appendix covers nearest neighbors and the curse of dimensionality, trees as adaptive nearest neighbors, equal weights for exchangeable predictors, and a Chebyshev bound relating ensemble error to margin and covariance between trees.

## From the literature

the fundamental problem of causal inference (Holland 1986); the Bayesian view of causal inference as a missing data problem (Rubin 1978); standard econometric models of the era failing to replicate the experimental benchmark (Lalonde 1986); a widely used sample of the Lalonde data (Dehejia and Wahba 1999); the propensity score as a predictor in BART to mitigate regularization induced confounding (Hahn, Murray and Carvalho 2020); the connection between classifier strength and correlation in voting ensembles (Amit, Blanchard and Wilder 1999); asymptotic one nearest neighbor error rate bounded by twice the Bayes risk (Cover and Hart 1967); central limit behavior of projections of the uniform distribution on a high dimensional ball (Maxwell; history in Diaconis and Freedman 1987; more general results in Klartag 2007); asymptotic theory of finite dimensional normed spaces (Milman and Schechtman 2009); a result on exchangeability supporting equal weight averaging of predictors (Marshall and Proschan 1965; see also Kingman 1978).

## New results

<!-- results:begin -->
No new results of this chapter are catalogued.
<!-- results:end -->

## Key terms

decision tree, regression tree, classification tree, CART, recursive binary splitting, cost complexity pruning, weakest link pruning, Gini index, cross entropy, bagging, bootstrap aggregation, random forest, gradient boosting, diamonds data, Boston housing data, BART, Bayesian additive regression trees, causal inference, potential outcomes, ATE, ATT, CATE, SUTVA, ignorability, positivity, propensity score, double machine learning, Lalonde, National Supported Work, curse of dimensionality, nearest neighbor, Bayes risk, exchangeability, bias variance tradeoff
