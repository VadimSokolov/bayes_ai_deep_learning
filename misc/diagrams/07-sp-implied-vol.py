"""Figure of the implied volatility of Everton vs West Ham. The curves and event times are read from fig/iv2.svg."""
import re
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt

plt.style.use('code/book.mplstyle')
svg = open('fig/iv2.svg').read()
minute = lambda x: (x - 79.16) / ((539.52 - 79.16) / 80)
goals = lambda y: (y - 73.44) / 138.6


def points(d):
    """Points of an SVG path made of M, L and H commands."""
    out, cmd, tok, i = [], 'M', re.findall(r'[A-Za-z]|-?[\d.]+', d), 0
    while i < len(tok):
        if tok[i].isalpha():
            cmd, i = tok[i], i + 1
        elif cmd == 'H':
            out.append((float(tok[i]), out[-1][1]))
            i += 1
        else:
            out.append((float(tok[i]), float(tok[i + 1])))
            i += 2
    return out


curves = []
for attr, d in re.findall(r'<path\b([^>]*?)\bd="([^"]*)"', svg):
    if len(d) > 1000:
        xy = np.array(points(d))
        curves.append(('#ff0000' in attr, minute(xy[:, 0]), goals(xy[:, 1])))
assert len(curves) == 9

fig, ax = plt.subplots(figsize=(4.7, 2.7), layout='constrained')
thin = sorted((c for c in curves if not c[0]), key=lambda c: c[2][0])
for k, (_, x, y) in enumerate(thin, 1):
    ax.plot(x, y, color='0.6', lw=0.7, ls='-')
    ax.text(x.min() - 1, y[np.argmin(x)], str(k), ha='right', va='center', fontsize=7)
_, x, y = next(c for c in curves if c[0])
ax.plot(x, y, color='black', lw=2.2, ls='-')
events = [(153.97, 'Goal E'), (274.81, 'Red card E'), (338.11, 'Half time'), (401.41, 'Goal E'), (528.01, 'Goal W'), (545.28, 'Goal W'), (591.31, 'Goal W')]
for i, (px, label) in enumerate(events):
    m = minute(px)
    ax.axvline(m, color='black', lw=0.5, ls=':', ymax=2.96 / 3.55)
    side = -1.2 if i == 4 else (1.2 if i == 5 else 0)
    ax.text(m + side, 3.02, label, rotation=90, ha='center', va='bottom', fontsize=7)
ax.set_xlim(-5, 95)
ax.set_ylim(0, 3.55)
ax.set_xticks(range(0, 91, 15))
ax.set_yticks(np.arange(0, 3.1, 0.5))
ax.set_xlabel('Minute')
ax.set_ylabel('Implied volatility (goals)')
fig.savefig('fig/diagrams/07-sp-implied-vol.png', dpi=400)
