"""Boxes and arrows (grey fills, Helvetica) for the pictures that need matplotlib. Pure box and arrow diagrams are drawn in TikZ, see misc/tikz/render.py.

  python3 misc/diagrams/NAME.py      writes fig/diagrams/NAME.png (400 dpi, for a text block 5.5 in wide)

Units are inches on the page. text sizes are points in print when the picture is included at its natural width (width = W/5.5).
"""
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.patches import FancyArrowPatch, FancyBboxPatch, Rectangle

plt.rcParams['font.family'] = 'sans-serif'
plt.rcParams['font.sans-serif'] = ['Helvetica', 'Arial', 'DejaVu Sans']
FILL, EDGE, INK = '#EDEDED', '#8A8A8A', '#1A1A1A'


def canvas(w, h):
    fig = plt.figure(figsize=(w, h))
    ax = fig.add_axes([0, 0, 1, 1])
    ax.set_xlim(0, w), ax.set_ylim(0, h), ax.axis('off')
    return fig, ax


def box(ax, x, y, w, h, text, size=8.5, fill=FILL, weight='normal', sub=None, dash=False, ink=INK):
    """A box centred at (x, y). sub is a second line in smaller type."""
    ax.add_patch(FancyBboxPatch((x - w / 2, y - h / 2), w, h, boxstyle='round,pad=0,rounding_size=0.04', fc=fill, ec=EDGE, lw=0.9, ls='--' if dash else '-', zorder=2))
    if sub:
        ax.text(x, y + 0.085, text, ha='center', va='center', fontsize=size, color=ink, weight=weight, zorder=3)
        ax.text(x, y - 0.095, sub, ha='center', va='center', fontsize=size - 1.3, color=ink, zorder=3)
    else:
        ax.text(x, y, text, ha='center', va='center', fontsize=size, color=ink, weight=weight, zorder=3, linespacing=1.25)


def group(ax, x0, y0, x1, y1, title='', size=8.5):
    ax.add_patch(Rectangle((x0, y0), x1 - x0, y1 - y0, fc='white', ec=EDGE, lw=0.8, zorder=0))
    ax.text((x0 + x1) / 2, y1 - 0.07, title, ha='center', va='top', fontsize=size, color=INK, zorder=3)


def arrow(ax, p, q, label='', size=8, bend=0.0, both=False, dash=False, dx=0.0, dy=0.0, ha='center'):
    ax.add_patch(FancyArrowPatch(p, q, arrowstyle='<|-|>' if both else '-|>', mutation_scale=8, lw=1.0, color=INK, ls='--' if dash else '-',
                                 connectionstyle=f'arc3,rad={bend}', shrinkA=0, shrinkB=0, zorder=1))
    if label:
        ax.text((p[0] + q[0]) / 2 + dx, (p[1] + q[1]) / 2 + dy, label, ha=ha, va='center', fontsize=size, color=INK, zorder=3)


def path(ax, pts, label='', at=None, size=8, dash=False):
    """A line through the points with an arrow head at the end."""
    for a, b in zip(pts[:-2], pts[1:-1]):
        ax.plot([a[0], b[0]], [a[1], b[1]], color=INK, lw=1.0, ls='--' if dash else '-', solid_capstyle='round', zorder=1)
    arrow(ax, pts[-2], pts[-1], dash=dash)
    if label:
        ax.text(*at, label, ha='center', va='center', fontsize=size, color=INK, zorder=3)


def save(fig, name):
    import os
    os.makedirs('fig/diagrams', exist_ok=True)
    fig.savefig(f'fig/diagrams/{name}.png', dpi=400, facecolor='white')
    w = fig.get_size_inches()[0]
    print(f'fig/diagrams/{name}.png  width={round(100 * w / 5.5)}%')
