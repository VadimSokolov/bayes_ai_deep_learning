import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from box import *

fig, ax = canvas(2.6, 2.3)
W, H = 1.15, 0.34
box(ax, 0.65, 2.08, W, H, 'Data Y')
box(ax, 1.95, 2.08, W, H, 'Latent noise Z')
box(ax, 0.65, 1.42, W, H, 'Statistics S(Y)')
box(ax, 1.95, 1.42, W, H, 'Embedding φ(Z)')
box(ax, 1.30, 0.80, W, H, 'Transport map H')
box(ax, 1.30, 0.20, 1.45, H, 'Posterior sample θ')
arrow(ax, (0.65, 1.91), (0.65, 1.59))
arrow(ax, (1.95, 1.91), (1.95, 1.59))
arrow(ax, (0.65, 1.25), (1.05, 0.97))
arrow(ax, (1.95, 1.25), (1.55, 0.97))
arrow(ax, (1.30, 0.63), (1.30, 0.37))
save(fig, '21-qnn-transport-map')
