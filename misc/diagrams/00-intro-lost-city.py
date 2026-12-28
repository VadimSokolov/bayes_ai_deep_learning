"""The three maps of fig/lost-city-likelihood-ratio.jpg without the slide title, with a colour bar that can be read. The slide has no scale of distance, so none is drawn. No value is changed:
the colour bar of the slide runs linearly from 2.1972 (= log 9) at the top to -5.1850 at the bottom."""
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt, numpy as np
from PIL import Image
plt.style.use('code/book.mplstyle')
im = np.asarray(Image.open('fig/lost-city-likelihood-ratio.jpg').convert('RGB'))
top, bot = 82, 333
fig = plt.figure(figsize=(4.7, 2.35), layout='none')
for k, x0 in enumerate((12, 162, 312)):
    w = 137; ax = fig.add_axes([0.005 + 0.275 * k, 0.10, 0.262, 0.89]); ax.axis('off')
    ax.imshow(im[top:bot, x0:x0 + w], interpolation='lanczos', aspect='equal')
    ax.set_xlim(0, w), ax.set_ylim(bot - top, 0)
bar = im[88:320, 468:474].mean(1, keepdims=True).astype('uint8')
cx = fig.add_axes([0.855, 0.16, 0.025, 0.78]); cx.imshow(bar, aspect='auto', extent=[0, 1, -5.1850, 2.1972]); cx.set_xticks([])
cx.yaxis.tick_right(), cx.yaxis.set_label_position('right'), cx.set_yticks([2, 0, -2, -4], ['2', '0', '\u22122', '\u22124']), cx.set_ylabel('Log likelihood ratio')
for s in cx.spines.values(): s.set_visible(True)
fig.savefig('fig/diagrams/00-intro-lost-city.png', dpi=300)
