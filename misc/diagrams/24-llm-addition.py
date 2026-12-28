"""The two paths by which Claude adds 36 and 59, after Lindsey et al. (2025)."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from box import *

fig, ax = canvas(5.1, 1.75)
box(ax, 0.42, 0.9, 0.66, 0.3, '36 + 59', size=8.5, fill='white')
for y, title, first, second, result in ((1.38, 'size of the sum, approximately', '36: from 22 to 38', '59: from 50 to 59', 'sum from 88 to 97'),
                                        (0.42, 'last digit of the sum, exactly', '36: ends in 6', '59: ends in 9', 'sum ends in 5')):
    ax.text(2.1, y + 0.29, title, ha='center', va='center', fontsize=7.5, color=INK)
    box(ax, 1.55, y, 1.02, 0.28, first, size=7.5)
    box(ax, 2.65, y, 1.02, 0.28, second, size=7.5)
    box(ax, 3.83, y, 1.08, 0.28, result, size=7.5)
    ax.text(2.1, y, '+', ha='center', va='center', fontsize=9, color=INK)
    arrow(ax, (3.16, y), (3.29, y))
    up = 1 if y > 0.9 else -1
    path(ax, [(0.42, 0.9 + 0.15 * up), (0.42, y), (1.04, y)])
    path(ax, [(4.37, y), (4.75, y), (4.75, 0.9 + 0.15 * up)])
box(ax, 4.75, 0.9, 0.5, 0.3, '95', size=8.5, fill='white')
save(fig, '24-llm-addition')
