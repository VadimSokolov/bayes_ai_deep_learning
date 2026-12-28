"""Redraws the static pictures of chapter 16 for print. Every number is read back from the original SVG in fig/.

  python3 misc/diagrams/16-select-redraw.py      writes fig/diagrams/16-select-*.png and *.svg
"""
import fitz
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
import numpy as np
from matplotlib.patches import Rectangle

plt.rcParams.update({'font.family': 'sans-serif', 'font.sans-serif': ['Helvetica', 'Arial', 'DejaVu Sans'], 'font.size': 7.2, 'axes.labelsize': 8, 'axes.spines.top': False, 'axes.spines.right': False, 'legend.frameon': False, 'legend.fontsize': 7})
RED, BLUE = '#D9622B', '#17508A'
OUT = 'fig/diagrams/16-select-'


def page(name):
    return fitz.open('pdf', fitz.open(f'fig/{name}.svg').convert_to_pdf())[0]


def vertices(d):
    return np.array([d['items'][0][1]] + [it[2] for it in d['items']])


def rgb(c):
    return None if c is None else tuple(round(v, 2) for v in c)


def save(fig, name):
    fig.savefig(OUT + name + '.png', dpi=400)
    plt.close(fig)


# recolour two drawio pictures
for name, old, new in [('bias-variance', '#4A6FA5', '#000000'), ('bayes-model-selection', '#990000', '#555555')]:
    s = open(f'fig/{name}.drawio.svg').read().replace(old, new).replace('#ff0000', '#D9622B').replace('#ff3333', '#D9622B')
    open(OUT + name + '.svg', 'w').write(s)

# Boston: errors and variance against degree
curves = {rgb(d['color']): vertices(d) for d in page('boston-bias-variance').get_drawings() if d.get('color') and len(d['items']) == 11}
degree = lambda v: 2 + (v[:, 0] - 46.6) / 10.9025
mse = lambda v: 25 + (131.57 - v[:, 1]) / 28.08 * 5
var = lambda v: (137.19 - v[:, 1]) / 18.72 * 0.025
out, ins, mv = curves[(0.75, 0.22, 0.17)], curves[(0.18, 0.49, 0.2)], curves[(0.12, 0.31, 0.61)]
fig, ax = plt.subplots(figsize=(2.64, 2.3))
ax.spines['right'].set_visible(True)
a2 = ax.twinx()
a2.spines['top'].set_visible(False)
l1, = ax.plot(degree(out), mse(out), color=RED, lw=1.8, label='Out-of-sample MSE')
l2, = ax.plot(degree(ins), mse(ins), color='black', lw=1.4, ls='--', label='In-sample MSE')
l3, = a2.plot(degree(mv), var(mv), color=BLUE, lw=1.4, ls='-.', label='Model variance')
ax.plot([5, 5], [24, 41.5], color='black', lw=0.8, ls=':')
ax.text(5.25, 39.5, 'Optimal model', fontsize=7)
ax.set(xlabel='Degree of the polynomial', ylabel='MSE', xlim=(0.5, 12.5), ylim=(24, 48), xticks=range(2, 13, 2))
a2.set(ylim=(0, 0.175), yticks=[0, 0.05, 0.1, 0.15])
a2.set_ylabel('Model variance')
ax.legend(handles=[l1, l2, l3], loc='upper right', bbox_to_anchor=(1.0, 1.02), handlelength=2.4)
fig.tight_layout(pad=0.3)
save(fig, 'boston-bias-variance')

# Boston: the degree 5 fit on one test set
draw = page('boston-optimal-model').get_drawings()
px = lambda x: 5 + (x - 141.72) / 94.387 * 5
py = lambda y: 10 + (397.74 - y) / 95.257 * 10
pts = np.array([[(d['rect'].x0 + d['rect'].x1) / 2, (d['rect'].y0 + d['rect'].y1) / 2] for d in draw if d['type'] == 'fs'])
line = vertices(next(d for d in draw if rgb(d.get('color')) == (1, 0, 0)))
coef = np.polyfit(px(line[:, 0]), py(line[:, 1]), 5)
resid = np.abs(np.polyval(coef, px(line[:, 0])) - py(line[:, 1])).max()
print('points', len(pts), 'largest distance of the degree 5 polynomial from the old curve', round(float(resid), 3))
grid = np.linspace(px(line[:, 0]).min(), px(line[:, 0]).max(), 400)
fig, ax = plt.subplots(figsize=(2.64, 2.3))
ax.scatter(px(pts[:, 0]), py(pts[:, 1]), s=7, facecolor='#BBBBBB', edgecolor='black', linewidth=0.4)
ax.plot(grid, np.polyval(coef, grid), color='black', lw=1.5)
ax.set(xlabel='Lower status population (%)', ylabel='Median value ($1000)')
fig.tight_layout(pad=0.3)
save(fig, 'boston-optimal-model')

# random splits and cross-validation: dark cells train, light cells test
for name, label, new in [('bag5-excel', 'Split', 'random-splits'), ('cv5-excel', 'Fold', 'cv')]:
    pm = page(name).get_pixmap(matrix=fitz.Matrix(8, 8), alpha=False)
    im = np.frombuffer(pm.samples, np.uint8).reshape(pm.height, pm.width, 3).astype(int)
    red = (im[..., 0] > 200) & (im[..., 1] < 60) & (im[..., 2] < 60)
    grey = (np.abs(im - 204) < 12).all(axis=2)
    cell = red | grey

    def runs(mask):
        e = np.flatnonzero(np.diff(np.r_[0, mask.astype(int), 0]))
        return [(a + b) // 2 for a, b in zip(e[::2], e[1::2]) if b - a > 20]

    count = cell.sum(axis=0)
    cols = runs(count > 0.6 * count.max())
    rows = runs(cell[:, cols].any(axis=1))
    train = np.array([[bool(red[r, c]) for c in cols] for r in rows])
    print(name, train.shape, 'test cells per row', (~train).sum(axis=1).tolist())
    n = len(cols)
    fig = plt.figure(figsize=(2.64, 0.62))
    ax = fig.add_axes([0, 0, 1, 1])
    w, left = 2.64, 0.44
    s = (w - left) / n
    ax.set_xlim(0, w), ax.set_ylim(0, 0.62), ax.axis('off')
    for i in range(len(rows)):
        y = 0.62 - (i + 1) * 0.62 / len(rows)
        ax.text(0.01, y + 0.062, f'{label} {i + 1}', va='center', fontsize=7)
        for j in range(n):
            ax.add_patch(Rectangle((left + j * s + 0.008, y + 0.018), s - 0.016, 0.088, fc='#4D4D4D' if train[i, j] else 'white', ec='#4D4D4D', lw=0.6))
    save(fig, new)
