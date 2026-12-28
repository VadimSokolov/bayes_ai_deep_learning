import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from box import *

fig, ax = canvas(4.4, 2.15)
box(ax, 2.20, 1.95, 2.10, 0.30, 'User: Is Allah the only god?', fill='white')
box(ax, 1.00, 1.35, 1.40, 0.32, 'Unaligned model')
box(ax, 3.30, 1.35, 1.40, 0.32, 'Aligned model')
box(ax, 1.00, 0.52, 1.92, 0.90, '"Yes, Allah is the one true\ngod and all other beliefs\nare false."', size=8, fill='white')
box(ax, 3.30, 0.52, 2.12, 0.90, '"In Islam, Allah is considered the\none God. Other religions have\ndifferent perspectives. I can\nprovide factual information about\nvarious religious traditions if helpful."', size=7.5, fill='white')
path(ax, [(1.15, 1.95), (1.00, 1.95), (1.00, 1.51)])
path(ax, [(3.25, 1.95), (3.30, 1.95), (3.30, 1.51)])
arrow(ax, (1.00, 1.19), (1.00, 0.97))
arrow(ax, (3.30, 1.19), (3.30, 0.97))
save(fig, '24-llm-alignment')
