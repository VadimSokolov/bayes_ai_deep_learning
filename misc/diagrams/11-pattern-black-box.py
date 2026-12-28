import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from box import *

fig, ax = canvas(2.2, 0.62)
box(ax, 1.10, 0.31, 0.80, 0.52, r'$f$', size=12, fill=INK, ink='white')
ax.text(0.12, 0.31, r'$x$', ha='center', va='center', fontsize=10, color=INK)
ax.text(2.08, 0.31, r'$y$', ha='center', va='center', fontsize=10, color=INK)
arrow(ax, (0.23, 0.31), (0.70, 0.31))
arrow(ax, (1.50, 0.31), (1.97, 0.31))
save(fig, '11-pattern-black-box')
