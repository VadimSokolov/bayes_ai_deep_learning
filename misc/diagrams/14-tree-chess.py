import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from box import *

fig, ax = canvas(5.2, 3.6)
H = 0.44


def node(x, y, pieces, question, w):
    box(ax, x, y, w, H, question, sub=pieces)


def leaf(x, y, piece):
    box(ax, x, y, 0.78, 0.30, piece, fill='white')


def branch(x, y, x_yes, y_yes, x_no, y_no):
    """Yes goes to the left, no to the right."""
    for cx, cy, lab, off, ha in ((x_yes, y_yes, 'yes', -0.07, 'right'), (x_no, y_no, 'no', 0.07, 'left')):
        p, q = (x, y - H / 2), (cx, cy)
        arrow(ax, p, q, lab, size=7.5, dx=off, dy=0.02 if lab == 'yes' else 0.05, ha=ha)


node(2.45, 3.33, 'King, Queen, Rook, Bishop, Knight, Pawn', 'Moves in a straight line?', 2.55)
node(1.75, 2.53, 'King, Queen, Rook, Bishop, Pawn', 'Moves diagonally?', 2.10)
leaf(4.05, 2.53, 'Knight')
node(1.20, 1.73, 'Bishop, King, Queen', 'Moves horizontally?', 1.45)
node(3.80, 1.73, 'Rook, Pawn', 'Many squares?', 1.20)
node(0.85, 0.93, 'King, Queen', 'Many squares?', 1.20)
leaf(2.25, 0.93, 'Bishop')
leaf(3.30, 0.93, 'Rook')
leaf(4.45, 0.93, 'Pawn')
leaf(0.45, 0.17, 'Queen')
leaf(1.55, 0.17, 'King')
branch(2.45, 3.33, 1.75, 2.75, 4.05, 2.68)
branch(1.75, 2.53, 1.20, 1.95, 3.80, 1.95)
branch(1.20, 1.73, 0.85, 1.15, 2.25, 1.08)
branch(3.80, 1.73, 3.30, 1.08, 4.45, 1.08)
branch(0.85, 0.93, 0.45, 0.32, 1.55, 0.32)
save(fig, '14-tree-chess')
