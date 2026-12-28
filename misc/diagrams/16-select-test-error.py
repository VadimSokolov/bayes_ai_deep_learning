"""Three estimates of the test error of a linear regression: one 20/80 split, five random splits, 5-fold cross-validation.

35 data sets of 100 points: x drawn from the grid -2, -1.99, ..., 2, y = 2 + 3x + N(0, 3^2). The curves are kernel density estimates
(normal kernel, Silverman's rule as in density() of R) of the 35 estimates of the mean squared error.
"""
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt

plt.style.use('code/book.mplstyle')
rng = np.random.default_rng(1)
n, grid = 100, np.linspace(-2, 2, 401)


def test_error(x, y, test):
    train = np.setdiff1d(np.arange(n), test)
    slope, intercept = np.polyfit(x[train], y[train], 1)
    return np.mean((y[test] - intercept - slope * x[test]) ** 2)


split, boot, cv = [], [], []
for _ in range(35):
    x = rng.choice(grid, n)
    y = 2 + 3 * x + rng.normal(0, 3, n)
    split.append(test_error(x, y, rng.choice(n, n // 5, replace=False)))
    boot.append(np.mean([test_error(x, y, rng.choice(n, n // 5, replace=False)) for _ in range(5)]))
    cv.append(np.mean([test_error(x, y, fold) for fold in np.array_split(rng.permutation(n), 5)]))

fig, ax = plt.subplots(figsize=(3.85, 2.2), layout='constrained')
at = np.linspace(0, 20, 500)
for v, label, style in ((split, '20/80 split', dict(color='#D9622B', ls='--', lw=1.3)), (cv, 'CV-5', dict(color='black', ls='-', lw=2.2)),
                        (boot, 'Bootstrap 20%', dict(color='#17508A', ls='-.', lw=1.3))):
    v = np.array(v)
    h = 0.9 * min(v.std(ddof=1), np.subtract(*np.percentile(v, (75, 25))) / 1.34) * len(v) ** -0.2
    density = np.exp(-0.5 * ((at[:, None] - v) / h) ** 2).mean(1) / (h * np.sqrt(2 * np.pi))
    ax.plot(at, np.where(density > 5e-4, density, np.nan), label=label, **style)
    print(f'{label}: mean {v.mean():.2f}, standard deviation {v.std(ddof=1):.2f}')
ax.axvline(9, color='black', lw=0.9, ls=':')
ax.text(8.7, 0.395, 'noise variance, 9', ha='right', va='top', fontsize=7)
ax.set(xlabel='Estimated out-of-sample MSE', ylabel='Density', xlim=(0, 20), ylim=(0, 0.4), xticks=range(0, 21, 5), yticks=(0, 0.1, 0.2, 0.3, 0.4))
ax.legend(loc='upper right', handlelength=2.6)
fig.savefig('fig/diagrams/16-select-test-error.png', dpi=400, facecolor='white')
