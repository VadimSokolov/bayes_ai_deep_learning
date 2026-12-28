import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from box import *

fig, ax = canvas(5.2, 2.15)
W, H = 1.35, 0.46
box(ax, 0.75, 1.10, W, H, 'Context', sub='goal, tools, history')
box(ax, 2.60, 1.10, W, H, 'Language model', sub='chooses an action')
box(ax, 4.45, 1.10, W, H, 'Orchestrator', sub='is it permitted?')
box(ax, 4.45, 0.26, W, H, 'Environment', sub='data, programs, people')
box(ax, 2.60, 1.94, W, 0.30, 'Answer', fill='white')
box(ax, 4.45, 1.94, W, 0.30, 'Log of every action', fill='white', size=8)
arrow(ax, (1.44, 1.10), (1.91, 1.10))
arrow(ax, (3.29, 1.10), (3.76, 1.10), 'tool call', dy=0.12, size=7.5)
arrow(ax, (4.45, 0.86), (4.45, 0.50), 'run', dx=0.10, size=7.5, ha='left')
arrow(ax, (4.45, 1.34), (4.45, 1.78))
arrow(ax, (2.60, 1.34), (2.60, 1.78), 'when done', dx=0.10, size=7.5, ha='left')
path(ax, [(4.02, 0.87), (4.02, 0.64), (1.08, 0.64), (1.08, 0.86)], 'refusal', at=(2.55, 0.74), size=7.5)
path(ax, [(3.76, 0.26), (0.55, 0.26), (0.55, 0.86)], 'observation', at=(2.05, 0.37), size=7.5)
save(fig, '25-robots-loop')
