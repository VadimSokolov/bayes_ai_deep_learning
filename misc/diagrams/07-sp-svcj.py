"""Graph of the stochastic volatility model with a common jump (SVCJ)."""
import os
import sys
sys.path.insert(0, os.path.dirname(__file__))
from box import arrow, box, canvas, save

fig, ax = canvas(3.6, 2.2)
xs = [1.05, 2.05, 3.05]
for x, s in zip(xs, ['t-1', 't', 't+1']):
    box(ax, x, 1.8, 0.56, 0.36, f'$v_{{{s}}}$', size=9)
    box(ax, x, 0.55, 0.56, 0.36, f'$y_{{{s}}}$', size=9, fill='white')
ax.text(2.05, 2.11, 'Latent variances', ha='center', fontsize=8)
ax.text(2.05, 0.18, 'Observed returns', ha='center', fontsize=8)
for a, b in zip(xs[:-1], xs[1:]):
    arrow(ax, (a + 0.28, 1.8), (b - 0.28, 1.8))
    arrow(ax, (a + 0.18, 1.62), (b - 0.18, 0.73))
box(ax, 0.42, 1.17, 0.62, 0.36, 'Jump $J_t$', size=8.5)
arrow(ax, (0.73, 1.28), (1.86, 1.62))
arrow(ax, (0.73, 1.07), (1.79, 0.64))
save(fig, '07-sp-svcj')
