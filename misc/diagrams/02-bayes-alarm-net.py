import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from box import *
from matplotlib.patches import Ellipse

fig, ax = canvas(2.4, 1.75)
for x, y, t in [(0.50, 1.33, 'Burglary\n(b)'), (1.90, 1.33, 'Alarm\n(a)'), (0.50, 0.40, 'Earthquake\n(e)'), (1.90, 0.40, 'Radio\n(r)')]:
    ax.add_patch(Ellipse((x, y), 0.90, 0.60, fc=FILL, ec=INK, lw=0.9, zorder=2))
    ax.text(x, y, t, ha='center', va='center', fontsize=8.5, color=INK, linespacing=1.25, zorder=3)
arrow(ax, (0.95, 1.33), (1.45, 1.33))
arrow(ax, (0.95, 0.40), (1.45, 0.40))
arrow(ax, (0.82, 0.61), (1.58, 1.12))
save(fig, '02-bayes-alarm-net')
