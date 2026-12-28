import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from box import *

fig, ax = canvas(5.4, 0.95)
W, H, y = 1.20, 0.50, 0.62
x = [0.62, 2.00, 3.38, 4.76]
box(ax, x[0], y, W, H, 'Draft model\nproposes $K$ tokens', size=8)
box(ax, x[1], y, W, H, 'Target model scores\nall $K$ in parallel', size=8)
box(ax, x[2], y, W, H, 'Accept a prefix', size=8)
box(ax, x[3], y, W, H, 'Add one token\nfrom the target', size=8)
for a, b in zip(x[:-1], x[1:]):
    arrow(ax, (a + W / 2, y), (b - W / 2, y))
path(ax, [(x[3], 0.37), (x[3], 0.14), (x[0], 0.14), (x[0], 0.37)], 'next round', at=(2.7, 0.23), size=7.5)
save(fig, '24-llm-speculative')
