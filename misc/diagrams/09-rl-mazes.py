"""Print version of the six maze screenshots (fig/maze*.jpg): same cells, arrows and shading, recoloured.

Policy panels: white background, grey walls, black arrows. Value panels: walls black, value in grey.
The goal is marked G. The "Iterations" strip and the frame are cut off.
"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFont

os.makedirs('fig/diagrams', exist_ok=True)
FONT = '/System/Library/Fonts/Helvetica.ttc'


def bbox(mask):
    y, x = np.nonzero(mask)
    return x.min(), y.min(), x.max() + 1, y.max() + 1


for name in ['maze0', 'maze13', 'maze23', 'mazev0', 'mazev15', 'mazev30']:
    a = np.asarray(Image.open(f'fig/{name}.jpg').convert('RGB')).astype(float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    red = (r > 180) & (g < 90) & (b < 90)
    lum = 0.299 * r + 0.587 * g + 0.114 * b
    if name.startswith('mazev'):
        out = lum
        inner = np.zeros(lum.shape, bool)
        inner[8:660, 8:-8] = lum[8:660, 8:-8] < 60
    else:
        teal = np.clip((g - r) / 128, 0, 1)
        arrow = np.clip((r - 20) / 225, 0, 1)
        out = 255 * (1 - arrow) * (1 - teal) + 110 * teal
        inner = (teal > 0.6) & (lum > 60)
        inner[660:] = False  # colour fringes of the caption text
    x0, y0, x1, y1 = bbox(inner)
    gx0, gy0, gx1, gy1 = bbox(red)
    img = Image.fromarray(np.clip(out, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(img)
    d.rectangle([gx0 - 1, gy0 - 1, gx1, gy1], fill=255, outline=0, width=3)
    d.text(((gx0 + gx1) / 2, (gy0 + gy1) / 2), 'G', fill=0, anchor='mm', font=ImageFont.truetype(FONT, int(0.85 * (gy1 - gy0)), index=1))
    img.crop((x0 - 2, y0 - 2, x1 + 2, y1 + 2)).save(f'fig/diagrams/09-rl-{name}.png')
