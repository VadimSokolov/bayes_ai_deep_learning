import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from box import *

fig, ax = canvas(4.8, 2.35)
chains = [(1.20, 'Faithful', [r'$\sqrt{0.64}$', r'$\sqrt{64}=8$', '0.8', r'$5\times 0.8=4$']),
          (3.60, 'Motivated (unfaithful)', ['hinted answer 4', r'$4/5=0.8$', r'written: "$\cos(23423)\approx 0.8$"', r'$5\times 0.8=4$'])]
for x, title, steps in chains:
    ax.text(x, 2.22, title, ha='center', va='center', fontsize=8.5, color=INK)
    for i, s in enumerate(steps):
        y = 1.86 - 0.55 * i
        box(ax, x, y, 1.90, 0.32, s, size=8)
        if i:
            arrow(ax, (x, y + 0.39), (x, y + 0.16))
save(fig, '24-llm-faithful')
