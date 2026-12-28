import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from box import *
from matplotlib.patches import Circle

fig, ax = canvas(4.1, 2.05)


def node(x, y, text):
    ax.add_patch(Circle((x, y), 0.19, fc=FILL, ec=EDGE, lw=0.9, zorder=2))
    ax.text(x, y, text, ha='center', va='center', fontsize=9, color=INK, zorder=3)


def var(x, y, text):
    ax.text(x, y, text, ha='center', va='center', fontsize=10, color=INK)


# composition
top = 1.80
var(0.15, top, r'$x$'), var(3.95, top, r'$y$')
for i, x in enumerate([1.05, 2.05, 3.05]):
    node(x, top, rf'$f_{i + 1}$')
for a, b in [(0.27, 0.86), (1.24, 1.86), (2.24, 2.86), (3.24, 3.83)]:
    arrow(ax, (a, top), (b, top))

# addition
mid = 0.72
var(0.15, mid, r'$x$'), var(3.95, mid, r'$y$')
node(2.85, mid, r'$+$')
for i, y in enumerate([1.22, 0.72, 0.22]):
    node(1.40, y, rf'$f_{i + 1}$')
    arrow(ax, (0.27, mid), (1.21, y))
    d = ((2.85 - 1.59) ** 2 + (mid - y) ** 2) ** 0.5
    arrow(ax, (1.59, y), (2.85 - 0.19 * (2.85 - 1.59) / d, mid - 0.19 * (mid - y) / d))
arrow(ax, (3.04, mid), (3.83, mid))
save(fig, '11-pattern-composition-addition')
