"""Exact density of the first coordinate of a uniform point in the unit ball of R^p: proportional to (1 - t^2)^((p-1)/2)."""
from math import exp, lgamma, pi, sqrt
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt

plt.style.use('code/book.mplstyle')

t = np.linspace(-0.35, 0.35, 601)
fig, axes = plt.subplots(1, 4, figsize=(5.5, 1.75), sharey=True, layout='constrained')
for ax, p in zip(axes, (100, 200, 300, 400)):
    c = exp(lgamma(p / 2 + 1) - lgamma((p + 1) / 2)) / sqrt(pi)
    ax.plot(t, c * (1 - t ** 2) ** ((p - 1) / 2), color='black', lw=1.5)
    ax.set_title(f'$p = {p}$', fontsize=8.4)
    ax.set_xticks([-0.2, 0, 0.2])
    ax.set_xlim(-0.35, 0.35), ax.set_ylim(0, 8.5)
    ax.set_xlabel(r'$e_1^\top Y$')
    ax.tick_params(labelsize=7.2)
axes[0].set_ylabel('Density')
fig.savefig('fig/diagrams/14-tree-hdball.png', dpi=400, facecolor='white')
