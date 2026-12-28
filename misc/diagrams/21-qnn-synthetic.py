"""Figure 21.2 in the common look. Every point and curve is read from the vector paths of fig/synthetic.svg; nothing is simulated or refitted.

  python3 misc/diagrams/21-qnn-synthetic.py      writes fig/diagrams/21-qnn-synthetic.png
"""
import re, xml.etree.ElementTree as ET
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt

plt.style.use('code/book.mplstyle')
H = 308.27189                                            # height of the source drawing
X = lambda u: -1 + 2 * (u - 54.26189) / (561.5718 - 54.26189)   # from the tick marks of the source
Y = lambda v: -2 + 5 * (v - 61.316) / (282.37129 - 61.316)
pts, curves = [], {}
for e in ET.parse('fig/synthetic.svg').getroot().iter('{http://www.w3.org/2000/svg}path'):
    s = e.get('stroke')
    m = [float(a) for a in re.findall(r'-?[\d.]+', e.get('transform', 'matrix(1,0,0,1,0,0)')[7:])]
    if s == '#1f77b4' and 54 < m[4] < 562:
        pts.append((X(m[4]), Y(H - m[5])))
    elif s in ('#008000', '#ff0000', '#0000ff'):
        n = [float(a) for a in re.findall(r'-?\d*\.?\d+', e.get('d'))]
        if len(n) > 8:                                   # longer than a legend sample
            curves[s, bool(e.get('stroke-dasharray'))] = ([X(a) for a in n[0::2]], [Y(b) for b in n[1::2]])
assert len(curves) == 6 and len(pts) > 9000, (len(curves), len(pts))

fig, ax = plt.subplots(figsize=(5.5, 2.8))
ax.scatter(*zip(*pts), s=0.6, c='#BBBBBB', linewidths=0, rasterized=True)
for (s, dashed), (x, y) in curves.items():
    ax.plot(x, y, color='#D55E00' if dashed else 'black', ls=(0, (4, 2)) if dashed else '-', lw=1.4, zorder=3 if dashed else 2)
for s, label in (('#ff0000', '0.95'), ('#0000ff', '0.5'), ('#008000', '0.05')):
    x, y = curves[s, False]
    ax.text(1.03, y[-1], label, va='center', fontsize=7.5)
ax.plot([], [], color='black', lw=1.4, label='fitted quantile')
ax.plot([], [], color='#D55E00', ls=(0, (4, 2)), lw=1.4, label='true quantile')
ax.legend(loc='lower center', bbox_to_anchor=(0.5, 1.0), ncol=2, frameon=False)
ax.set_xlim(-1.05, 1.12), ax.set_xlabel('x'), ax.set_ylabel('y')
for k in ('top', 'right'):
    ax.spines[k].set_visible(False)
fig.tight_layout(pad=0.3)
fig.savefig('fig/diagrams/21-qnn-synthetic.png', dpi=400)
print(len(pts), 'points')
