"""Redraw the six panels of the tree / network space partition figure in gray.

Points and tree splits are read from fig/*_data_tree.svg, the network regions from fig/*_data_dl.png.
Each tree panel is mapped onto the coordinates of its network panel (an affine map fitted to the points),
so the two rows show the same points on the same axes. The two spiral panels hold different point samples,
so there the points of the network panel are found in its picture. Run from the book folder.
"""
import re
import numpy as np
import matplotlib.pyplot as plt
from PIL import Image
from scipy import ndimage
from scipy.optimize import differential_evolution

RED, GREEN = "#ff0000", "#00cd00"


def read_svg(name):
    s = open(f"fig/{name}_data_tree.svg").read()
    pts, lab, segs = [], [], []
    for p in re.findall(r"<path [^>]*/>", s):
        d = re.search(r' d="([^"]+)"', p).group(1)
        fill = re.search(r'fill="([^"]+)"', p)
        if fill is None:
            continue
        fill = fill.group(1)
        if fill in (RED, GREEN):
            v = np.array(re.findall(r"-?[\d.]+", d), float).reshape(-1, 2)
            pts.append((v.min(0) + v.max(0)) / 2)
            lab.append(int(fill == GREEN))
        elif 'stroke="#000000"' in p and not d.startswith("M14.4 14.4H"):
            w = float(re.search(r'stroke-width="([\d.]+)"', p).group(1))
            cur, path = None, []
            for c, a in re.findall(r"([MHVL])([^MHVLZ]*)", d):
                a = [float(t) for t in a.split()]
                if c in "ML":
                    cur = [a[0], a[1]]
                elif c == "H":
                    cur = [a[0], cur[1]]
                else:
                    cur = [cur[0], a[0]]
                path.append(cur)
            segs.append((np.array(path), w))
    return np.array(pts), np.array(lab), segs


def read_png(name):
    a = np.asarray(Image.open(f"fig/{name}_data_dl.png").convert("RGB"), float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    green_pt = (r < 135) & (g > 130) & (g < 220)
    red_pt = (r > 150) & (r < 225) & (g < 130)
    bg_green = (np.abs(r - 154) < 12) & (g > 235)
    bg_red = (r > 235) & (np.abs(g - 151) < 12)
    # region of every pixel: that of the nearest pure background pixel
    idx = ndimage.distance_transform_edt(~(bg_green | bg_red), return_distances=False, return_indices=True)
    return bg_red[idx[0], idx[1]], (red_pt, green_pt)


def fit(pts, lab, masks):
    h, w = masks[0].shape
    blur = [ndimage.gaussian_filter(m.astype(float), 3) for m in masks]

    def score(p):
        x, y = p[0] * pts[:, 0] + p[1], p[2] * pts[:, 1] + p[3]
        inside = (x >= 0) & (x < w - 1) & (y >= 0) & (y < h - 1)
        v = np.zeros(len(pts))
        for k in (0, 1):
            m = inside & (lab == k)
            v[m] = ndimage.map_coordinates(blur[k], [y[m], x[m]], order=1)
        return -v.sum() / len(pts)

    best = None
    for sign in (1, -1):
        bounds = [(0.5, 2.5), (-600, 600), sorted((0.5 * sign, 2.5 * sign)), (-600, 1400)]
        for seed in range(3):
            res = differential_evolution(score, bounds, seed=seed, popsize=80, maxiter=300, tol=1e-8)
            if best is None or res.fun < best.fun:
                best = res
    return best.x, -best.fun


def draw(path, lab, xy, lim, size, region=None, segs=()):
    fig = plt.figure(figsize=(1.75, 1.75))
    ax = fig.add_axes([0.01, 0.01, 0.98, 0.98])
    if region is not None:
        ax.imshow(np.where(region, 0.82, 1.0), cmap="gray", vmin=0, vmax=1, interpolation="nearest")
        ax.contour(region.astype(float), [0.5], colors="black", linewidths=0.7)
    for seg, lw in segs:
        ax.plot(seg[:, 0], seg[:, 1], color="black", lw=0.7)
    for k, face in ((0, "white"), (1, "black")):
        m = lab == k
        ax.scatter(xy[m, 0], xy[m, 1], s=size, c=face, edgecolors="black", linewidths=0.5, zorder=3, clip_on=False)
    ax.set_xlim(lim[0], lim[1])
    ax.set_ylim(lim[3], lim[2])
    ax.set_xticks([])
    ax.set_yticks([])
    for s in ax.spines.values():
        s.set_color("0.6")
        s.set_linewidth(0.5)
    fig.savefig(path, dpi=400)
    plt.close(fig)


def centres(mask, radius=11):
    """Centres of the drawn points, found by covering the point pixels with disks, largest gain first."""
    y, x = np.mgrid[-radius:radius + 1, -radius:radius + 1]
    disk = (x**2 + y**2 <= radius**2).astype(float)
    mask = ndimage.binary_closing(mask, iterations=2)
    pad = np.pad(mask.astype(float), radius)
    fit_ok = ndimage.correlate(pad, disk) / disk.sum() > 0.6
    left, found = pad.copy(), []
    while True:
        gain = ndimage.correlate(left, disk, mode="constant") * fit_ok
        r, c = np.unravel_index(np.argmax(gain), gain.shape)
        if gain[r, c] < 0.3 * disk.sum():
            return np.array(found, float)
        found.append((c - radius, r - radius))
        left[r - radius:r + radius + 1, c - radius:c + radius + 1] *= 1 - disk


def network_points(name):
    a = np.asarray(Image.open(f"fig/{name}_data_dl.png").convert("RGB"), float)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    bg = ((np.abs(r - 154) < 12) & (g > 235)) | ((r > 235) & (np.abs(g - 151) < 12))
    point = ~bg & (np.maximum(np.abs(r - g), np.abs(g - b)) > 25)
    point = ndimage.binary_opening(point, iterations=2)
    red, green = centres(point & (r > g)), centres(point & (g > r))
    print(name, "points found in the network panel:", len(red), len(green))
    return np.vstack([red, green]), np.r_[np.zeros(len(red), int), np.ones(len(green), int)]


for name in ("simple", "circle"):
    pts, lab, segs = read_svg(name)
    if name == "simple":  # the file shows the fitted values of a tree with one split; draw the split itself
        segs = [(np.array([[323.12, -2000.0], [323.12, 2000.0]]), 0.75)]
    region, masks = read_png(name)
    p, q = fit(pts, lab, masks)
    move = lambda v: np.column_stack([p[0] * v[:, 0] + p[1], p[2] * v[:, 1] + p[3]])
    xy = move(pts)
    h, w = region.shape
    # classes in the files: 0 red, 1 green
    lim = (min(0, xy[:, 0].min() - 12), max(w, xy[:, 0].max() + 12), min(0, xy[:, 1].min() - 12), max(h, xy[:, 1].max() + 12))
    inside = ((xy >= 0) & (xy < [w, h])).all(1)
    print(name, "map", p.round(3), "match", round(q, 3), "points", len(pts), "inside network panel", inside.sum(),
          "limits", np.round(lim))
    size = 16
    draw(f"fig/diagrams/19-theorydl-{name}-tree.png", lab, xy, lim, size, segs=[(move(s), lw) for s, lw in segs])
    draw(f"fig/diagrams/19-theorydl-{name}-network.png", lab[inside], xy[inside], (0, w, 0, h), size, region=region)

pts, lab, segs = read_svg("spiral")
lim = (14.4, 707.0, 509.0, 14.4)  # the frame of the file; svg y points up
draw("fig/diagrams/19-theorydl-spiral-tree.png", lab, pts, (lim[0], lim[1], lim[3], lim[2]), 7, segs=segs)
region, _ = read_png("spiral")
xy, lab = network_points("spiral")
draw("fig/diagrams/19-theorydl-spiral-network.png", lab, xy, (0, region.shape[1], 0, region.shape[0]), 7, region=region)
