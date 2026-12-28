import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from box import *

fig, ax = canvas(2.8, 1.9)
box(ax, 1.40, 1.70, 0.80, 0.28, 'Woman')
for x, group_, share, rate, prod in [(0.70, 'Smoker', 'y', '13x', '13xy'), (2.10, 'Nonsmoker', '1 − y', 'x', 'x(1 − y)')]:
    box(ax, x, 1.02, 0.90, 0.28, group_)
    box(ax, x, 0.20, 1.00, 0.30, f'Cancer: {prod}', fill='white')
    side = -1 if x < 1.4 else 1
    arrow(ax, (1.40 + side * 0.25, 1.56), (x, 1.16))
    ax.text(1.40 + side * 0.66, 1.42, share, ha='center', va='center', fontsize=8.5, color=INK)
    arrow(ax, (x, 0.88), (x, 0.35), rate, dx=0.08 * side, ha='left' if side > 0 else 'right', size=8.5)
save(fig, '02-bayes-lungcancer')
