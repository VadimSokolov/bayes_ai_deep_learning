"""Figure of the Super Bowl score model: density of the final margin and second-half paths (mu = -4, sigma = 12.9).
The first-half path is the one of fig/hal-vol-new.svg."""
import re
from statistics import NormalDist
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt

plt.style.use('code/book.mplstyle')
mu, sigma, n = -4, 12.9, 200
paths = re.findall(r'<path\b[^>]*?\bd="([^"]*)"', open('fig/hal-vol-new.svg').read())
d = next(p for p in paths if p.startswith('m 307.59,402.18'))
dy = [float(v.split(',')[1]) for v in d[1:].split()[1:]]
half = np.concatenate([[0], np.cumsum(dy)]) / 2.875  # SVG units per point
assert len(half) == n // 2 + 1

fig, (a, b) = plt.subplots(1, 2, figsize=(5.5, 1.7), layout='constrained')
x = np.linspace(-45, 40, 400)
dist = NormalDist(mu, sigma)
f = np.array([dist.pdf(v) for v in x])
a.plot(x, f, color='black', lw=1.5, ls='-')
a.fill_between(x[x >= 0], f[x >= 0], color='0.78')
a.axvline(mu, color='black', lw=0.8, ls='--')
p = 1 - dist.cdf(0)
assert abs(p - 0.378) < 0.001
a.annotate(f'$P(X_1>0)={p:.3f}$', xy=(7, dist.pdf(7) / 2), xytext=(9, 0.026), fontsize=7.5, arrowprops=dict(arrowstyle='-', lw=0.6))
a.text(mu - 1.5, 0.0325, r'$\mu=-4$', ha='right', fontsize=7.5)
a.set_ylim(0, 0.036)
a.set_xlabel('Final margin $X_1$ (points)')
a.set_yticks([0, 0.01, 0.02, 0.03])
a.set_ylabel('Density')

rng = np.random.default_rng(92)
t = np.arange(n + 1) / n
for _ in range(30):
    steps = rng.normal(mu / n, sigma / np.sqrt(n), n // 2)
    b.plot(t[n // 2:], half[-1] + np.concatenate([[0], np.cumsum(steps)]), color='0.65', lw=0.5, ls='-')
b.plot(t[:n // 2 + 1], half, color='black', lw=1.2, ls='-')
b.axvline(0.5, color='black', lw=0.6, ls=':')
b.set_yticks([-20, -10, 0, 10, 20])
b.set_xlabel('Time $t$')
b.set_ylabel('Lead $X_t$ (points)')
fig.savefig('fig/diagrams/07-sp-superbowl-vol.png', dpi=400)
