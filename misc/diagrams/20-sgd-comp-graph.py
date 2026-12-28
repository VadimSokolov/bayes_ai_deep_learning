import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from box import *

fig, ax = canvas(5.5, 2.9)
W, H = 1.16, 0.46
g = 'v3(1-v3)'
nodes = {  # name: (x, y, value, gradient)
    'x': (0.64, 2.62, 'x = 2', f'∇x = w × {g}'),
    'w': (0.64, 1.82, 'w = 3', f'∇w = x × {g}'),
    'v1': (2.40, 2.22, 'v1 = w × x = 6', f'∇v1 = {g}'),
    'b': (4.82, 2.62, 'b = -5', f'∇b = {g}'),
    'v2': (4.82, 1.67, 'v2 = v1 + b = 1', f'∇v2 = {g}'),
    'neg': (4.82, 0.72, '-v2 = -1', f'∇(-v2) = -{g}'),
    'exp': (3.42, 0.72, 'exp(-v2) = 0.368', '∇exp = -v3²'),
    'add': (2.02, 0.72, '1 + exp(-v2) = 1.368', '∇add = -v3²'),
    'v3': (0.64, 0.72, 'v3 = 1/1.368 = 0.731', '∇v3 = 1'),
}
for k, (x, y, a, b) in nodes.items():
    box(ax, x, y, 1.22 if k in ('add', 'v3') else W, H, a, size=8, sub=' ', fill='white' if k == 'v3' else FILL)
    ax.texts[-1].remove()
    ax.text(x, y - 0.095, b, ha='center', va='center', fontsize=7.5, color=INK, zorder=3)
box(ax, 2.02, 0.16, 0.30, 0.24, '1', size=8)


def pair(p, q, off=0.055):
    """Solid arrow p to q (forward pass) and dashed arrow q to p (backward pass)."""
    dx, dy = q[0] - p[0], q[1] - p[1]
    n = (dx * dx + dy * dy) ** 0.5
    ox, oy = -dy / n * off, dx / n * off
    arrow(ax, (p[0] + ox, p[1] + oy), (q[0] + ox, q[1] + oy))
    arrow(ax, (q[0] - ox, q[1] - oy), (p[0] - ox, p[1] - oy), dash=True)


pair((1.23, 2.60), (1.81, 2.33))
pair((1.23, 1.84), (1.81, 2.11))
pair((2.99, 2.22), (4.23, 1.75))
pair((4.82, 2.38), (4.82, 1.91))
pair((4.82, 1.43), (4.82, 0.96))
pair((4.23, 0.72), (4.01, 0.72))
pair((2.83, 0.72), (2.64, 0.72))
pair((1.40, 0.72), (1.26, 0.72))
pair((2.02, 0.29), (2.02, 0.48))

# key
arrow(ax, (3.30, 0.22), (3.70, 0.22))
ax.text(3.76, 0.22, 'forward', va='center', fontsize=7.5, color=INK)
arrow(ax, (4.35, 0.22), (4.75, 0.22), dash=True)
ax.text(4.81, 0.22, 'backward', va='center', fontsize=7.5, color=INK)
save(fig, '20-sgd-comp-graph')
