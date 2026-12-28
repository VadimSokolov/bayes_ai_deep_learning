"""The three panels of the Wang distortion figure, from the formulas of the example: prior N(0, 5), y ~ N(theta, 10), n = 100, mean 3.

  python3 misc/diagrams/21-qnn-wang.py      writes fig/diagrams/21-qnn-wang-{a,b,c}.png
"""
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from scipy.stats import norm

plt.style.use('code/book.mplstyle')
mu, a2, s2, n, ybar = 0, 5, 10, 100, 3
t = s2 + n * a2
m1, v1 = (s2 * mu + n * a2 * ybar) / t, a2 * s2 / t
l1 = np.sqrt(a2 / v1)
l0 = np.sqrt(a2) * l1 * (n * ybar - n * mu) / t
th = np.linspace(-6, 6, 1201)
post, prior, lik = norm(m1, np.sqrt(v1)), norm(mu, np.sqrt(a2)), norm(ybar, np.sqrt(s2 / n))


def panel(name, xlabel, ylabel):
    fig, ax = plt.subplots(figsize=(1.8, 2.0))
    ax.set_xlabel(xlabel), ax.set_ylabel(ylabel)
    for k in ('top', 'right'):
        ax.spines[k].set_visible(False)
    yield ax
    fig.tight_layout(pad=0.2)
    fig.savefig(f'fig/diagrams/21-qnn-wang-{name}.png', dpi=400)


for ax in panel('a', r'$\theta$', 'Density'):
    ax.plot(th, post.pdf(th), 'k-', lw=1.3, label='posterior')
    ax.plot(th, prior.pdf(th), 'k--', lw=1.3, label='prior')
    ax.plot(th, lik.pdf(th), color='#D55E00', ls=':', lw=1.6, label='likelihood')
    ax.legend(loc='upper left', frameon=False, fontsize=7, handlelength=1.5)
    ax.set_xticks([-6, -3, 0, 3, 6])
for ax in panel('b', 'p', 'g(p)'):
    p = np.linspace(0, 1, 2001)
    ax.plot(p, norm.cdf(l1 * norm.ppf(p) + l0), 'k-', lw=1.3)
    ax.plot([0, 1], [0, 1], 'k--', lw=0.8)
for ax in panel('c', r'$\theta$', 'Survival function'):
    ax.plot(th, post.sf(th), 'k-', lw=1.3, label='posterior')
    ax.plot(th, prior.sf(th), 'k--', lw=1.3, label='prior')
    ax.legend(loc='lower left', frameon=False, fontsize=7, handlelength=1.5)
    ax.set_xticks([-6, -3, 0, 3, 6])
