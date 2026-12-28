"""Tree and random forest kernels. The forest weights are read back from the cells of fig/rf_kernel.svg through its own colour bar."""
import re
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt

plt.style.use('code/book.mplstyle')

cells, bar = [], []
pat = re.compile(r'd="M([\d.]+) ([\d.]+)H([\d.]+)V([\d.]+)H[\d.]+Z" fill="#(\w{6})"')
for x0, y0, x1, y1, col in pat.findall(open('fig/rf_kernel.svg').read()):
    rgb = [int(col[i:i + 2], 16) for i in (0, 2, 4)]
    (bar if float(x0) > 470 else cells).append((float(x0), float(y0), float(y1), rgb))
lo, hi = min(b[1] for b in bar), max(b[2] for b in bar)
bar_rgb = np.array([b[3] for b in bar])
bar_w = np.array([((b[1] + b[2]) / 2 - lo) / (hi - lo) for b in bar])
xs, ys = sorted({c[0] for c in cells}), sorted({c[1] for c in cells})
W = np.full((len(ys), len(xs)), np.nan)
for x0, y0, _, rgb in cells:
    W[ys.index(y0), xs.index(x0)] = bar_w[((bar_rgb - rgb) ** 2).sum(1).argmin()]
assert not np.isnan(W).any(), W.shape

fig = plt.figure(figsize=(5.5, 2.45))
a = fig.add_axes([0.08, 0.17, 0.33, 0.33 * 5.5 / 2.45])
b = fig.add_axes([0.51, 0.17, 0.33, 0.33 * 5.5 / 2.45])
cax = fig.add_axes([0.865, 0.17, 0.022, 0.33 * 5.5 / 2.45])
a.add_patch(plt.Rectangle((0.4, 0.4), 0.2, 0.2, fc='0.45', ec='none'))
for v in (0.4, 0.6):
    a.axvline(v, color='black', lw=0.6), a.axhline(v, color='black', lw=0.6)
im = b.imshow(W, origin='lower', extent=(0, 1, 0, 1), cmap='Greys', vmin=0, vmax=1, interpolation='nearest')
for ax, title in ((a, '(a) Tree'), (b, '(b) Random forest')):
    ax.set(xlim=(0, 1), ylim=(0, 1), xticks=np.arange(0, 1.01, 0.2), yticks=np.arange(0, 1.01, 0.2))
    ax.set_xlabel(r'$x_1$'), ax.set_ylabel(r'$x_2$')
    ax.set_title(title, fontsize=8.4)
    ax.tick_params(labelsize=7.2)
cb = fig.colorbar(im, cax=cax)
cb.set_label('Weight', fontsize=8.4)
cb.ax.tick_params(labelsize=7.2)
fig.savefig('fig/diagrams/14-tree-kernel.png', dpi=400, facecolor='white')
print(W.shape, W.min(), W.max())
