"""Mudslide decision tree (chapter 4): on each branch the probability, the cost of the branch and the expected total cost."""
from box import arrow, box, canvas, save

W, H = 5.5, 3.4
fig, ax = canvas(W, H)
BH = 0.28


def node(x, y, text, w=0.8):
    box(ax, x, y, w, BH, text)


def branch(x0, y0, x1, y1, label):
    """An arrow with its label on the outer side, so that the labels of two branches cannot meet."""
    arrow(ax, (x0, y0 - BH / 2), (x1, y1 + BH / 2))
    side = -1 if x1 < x0 else 1
    gap = 0.04 + 0.14 * abs(x1 - x0) / (y0 - y1 - BH)
    ax.text((x0 + x1) / 2 + gap * side, (y0 + y1) / 2, label, ha='right' if side < 0 else 'left', va='center', fontsize=7.8, linespacing=1.3)


y = [3.22, 2.26, 1.22, 0.18]
node(3.05, y[0], 'Decision')
node(1.7, y[1], 'Wall')
node(4.4, y[1], 'No wall')
node(1.15, y[2], 'Slide')
node(2.25, y[2], '10,000')
node(3.85, y[2], '100,000')
node(4.95, y[2], '0')
node(0.65, y[3], '10,000')
node(1.65, y[3], '110,000')

branch(3.05, y[0], 1.7, y[1], 'Build\n\\$10,000, \\$10,050')
branch(3.05, y[0], 4.4, y[1], "Don't build\n\\$0, \\$1,000")
branch(1.7, y[1], 1.15, y[2], 'Slide, 0.01\n\\$0, \\$15,000')
branch(1.7, y[1], 2.25, y[2], 'No slide, 0.99\n\\$0, \\$10,000')
branch(4.4, y[1], 3.85, y[2], 'Slide, 0.01\n\\$100,000, \\$100,000')
branch(4.4, y[1], 4.95, y[2], 'No slide, 0.99\n\\$0, \\$0')
branch(1.15, y[2], 0.65, y[3], 'Hold, 0.95\n\\$0, \\$10,000')
branch(1.15, y[2], 1.65, y[3], 'Not hold, 0.05\n\\$100,000, \\$110,000')
save(fig, '04-dec-mudslide')
