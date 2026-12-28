"""Markov reward process of the student example (data/student-mdp.tab, data/student-reward.tab)."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from box import *

fig, ax = canvas(5.5, 3.3)


def node(x, y, name, r, w=0.75):
    box(ax, x, y, w, 0.42, name, sub=f'R = {r}')


top, mid, low = 2.72, 1.65, 0.35
node(1.0, top, 'Facebook', '−1', 0.85)
node(4.35, top, 'Sleep', '0')
node(1.0, mid, 'Class 1', '−2')
node(2.4, mid, 'Class 2', '−2')
node(3.75, mid, 'Class 3', '−2')
node(4.92, mid, 'Pass', '10', 0.6)
node(2.4, low, 'Pub', '3')
node(4.35, low, 'Fail', '−20')

# Facebook
path(ax, [(0.575, 2.84), (0.25, 2.84), (0.25, 2.60), (0.575, 2.60)], '0.9', (0.11, top))
arrow(ax, (0.82, 2.51), (0.82, 1.86), '0.1', dx=-0.13)
arrow(ax, (1.18, 1.86), (1.18, 2.51), '0.5', dx=0.13)
# classes
arrow(ax, (1.375, mid), (2.025, mid), '0.5', dy=0.1)
arrow(ax, (2.775, mid), (3.375, mid), '0.8', dy=0.1)
arrow(ax, (4.125, mid), (4.62, mid), '0.6', dy=0.1)
arrow(ax, (2.6, 1.86), (3.975, 2.62), '0.2', dy=0.13, dx=-0.08)
arrow(ax, (4.92, 1.86), (4.55, 2.51), '1.0', dx=0.14)
# Pub
arrow(ax, (2.025, 0.45), (1.0, 1.44), '0.2', dx=-0.14, dy=-0.04)
arrow(ax, (2.3, 0.56), (2.3, 1.44), '0.3', dx=-0.14)
arrow(ax, (2.62, 0.56), (3.48, 1.44), '0.3', dx=-0.14, dy=0.05)
arrow(ax, (3.78, 1.44), (2.775, 0.42), '0.4', dx=0.14, dy=-0.05)
arrow(ax, (2.775, 0.28), (3.975, 0.28), '0.2', dy=0.1)
# to Sleep
path(ax, [(4.725, low), (5.4, low), (5.4, top), (4.725, top)], '1.0', (5.27, 0.95))
path(ax, [(4.22, 2.93), (4.22, 3.16), (4.48, 3.16), (4.48, 2.93)], '1.0', (4.68, 3.13))
save(fig, '09-rl-student-chain')
