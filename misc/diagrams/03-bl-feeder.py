import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from box import *
from matplotlib.patches import Circle

fig, ax = canvas(2.4, 2.3)
group(ax, 0.35, 0.10, 2.05, 1.40)
ax.text(1.97, 0.18, 'i = 1, ..., 6', ha='right', va='bottom', fontsize=8, color=INK)


def node(x, y, text, fill='white'):
    ax.add_patch(Circle((x, y), 0.20, fc=fill, ec=INK, lw=0.9, zorder=2))
    ax.text(x, y, text, ha='center', va='center', fontsize=9, color=INK, zorder=3)


node(0.75, 1.98, r'$m$')
node(1.65, 1.98, r'$a$')
node(1.20, 1.10, r'$\lambda_i$')
node(1.20, 0.42, r'$y_i$', fill=FILL)
arrow(ax, (0.84, 1.80), (1.11, 1.28))
arrow(ax, (1.56, 1.80), (1.29, 1.28))
arrow(ax, (1.20, 0.90), (1.20, 0.62))
save(fig, '03-bl-feeder')
