"""Vector plots of chapter 17: traffic trend filtering, ridge coefficients, level sets.

The traffic speeds and the histogram counts are read back from the coordinates
of the old SVG figures, which are the only copy of those numbers here.
"""
import re
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np
from scipy.linalg import solve_banded

plt.style.use("code/book.mplstyle")
plt.rcParams.update({"savefig.bbox": None, "font.size": 8, "axes.labelsize": 8, "xtick.labelsize": 7,
                     "ytick.labelsize": 7, "legend.fontsize": 7, "svg.fonttype": "path"})
OUT = "fig/diagrams/17-theoryai-"


def save(fig, name):
    fig.savefig(OUT + name + ".svg", metadata={"Date": None})
    fig.savefig("misc/update-1224/draft/17-" + name + ".png", dpi=200)
    plt.close(fig)


def speeds():
    """Five minute speeds (m/s) of October 22, 2013 and the old fitted values."""
    s = open("fig/day_295_tf.svg").read()
    d = re.search(r'stroke="#000000" d="(M47\.43 [^"]{1000,})"', s).group(1)
    pts, cmd, num = [], "M", []
    for tok in re.findall(r"[MLHV]|[\d.]+", d):
        if tok in "MLHV":
            cmd = tok
            continue
        num.append(float(tok))
        if cmd in "ML" and len(num) == 2:
            pts.append(tuple(num))
            num = []
        elif cmd in "HV" and num:
            x0, y0 = pts[-1]
            pts.append((num[0], y0) if cmd == "H" else (x0, num[0]))
            num = []
    xy = np.array(pts)
    val = lambda y: 5 + (y - 57.19) * 10 / (126.02 - 57.19)
    hour = (xy[:, 0] - xy[0, 0]) / (xy[-1, 0] - xy[0, 0]) * (len(xy) - 1) / 12
    old = np.array(re.findall(r'<circle cx="([\d.]+)" cy="([\d.]+)" r="[\d.]+" fill="#ff0000"', s), float)
    old[:, 1] = 261 - old[:, 1]
    return hour, val(xy[:, 1]), np.array(old), xy[:, 0], val


def trend_filter(y, lam, rho=None, iters=20000):
    """l1 trend filtering, (1/2)|y - f|^2 + lam |D2 f|_1, by ADMM."""
    n, rho = len(y), rho or max(lam, 1.0)
    D = np.diff(np.eye(n), 2, axis=0)
    A = np.eye(n) + rho * D.T @ D
    ab = np.array([[A[i, i + k] if 0 <= i + k < n else 0 for i in range(n)] for k in (-2, -1, 0, 1, 2)])
    band = np.zeros((5, n))
    for r, k in enumerate((2, 1, 0, -1, -2)):
        d = np.diag(A, k)
        band[r, max(k, 0): max(k, 0) + len(d)] = d
    DT = lambda v: np.convolve(v, (1, -2, 1))  # D'v
    z, u = np.diff(y, 2), np.zeros(n - 2)
    for _ in range(iters):
        f = solve_banded((2, 2), band, y + rho * DT(z - u), check_finite=False)
        v = np.diff(f, 2) + u
        z = np.sign(v) * np.maximum(np.abs(v) - lam / rho, 0)
        u = v - z
    return f


def hours_axes():
    fig, ax = plt.subplots(figsize=(5.5, 2), layout="constrained")
    ax.set(xlabel="Hour of day", ylabel="Speed (m/s)", xlim=(-0.3, 24.3), ylim=(2, 33),
           xticks=range(0, 25, 4))
    return fig, ax


hour, y, old, px, val = speeds()
print("n", len(y), "range", y.min().round(1), y.max().round(1), "old fit points", len(old))

# lambda of the old lower panel: the one whose fit is closest to its plotted points
oi = np.array([np.argmin(abs(px - p)) for p in old[:, 0]])
err = {l: np.sqrt(np.mean((trend_filter(y, l, iters=4000)[oi] - val(old[:, 1])) ** 2))
       for l in (10, 20, 30, 40, 50, 60, 80, 100, 130)}
best = min(err, key=err.get)
print({k: round(float(v), 2) for k, v in err.items()}, "best", best)

fig, ax = hours_axes()
ax.plot(hour, y, "o", ms=1.8, color="0.6", mew=0)
for lam, ls in ((5, "-"), (50, "--"), (500, ":")):
    ax.plot(hour, trend_filter(y, lam), color="black", lw=1.1, ls=ls, label=rf"$\lambda$ = {lam}")
ax.legend(frameon=False, ncol=3, loc="lower center", bbox_to_anchor=(0.5, 0.98))
save(fig, "traffic-l1")

fig, ax = hours_axes()
ax.plot(hour, y, "o", ms=1.8, color="0.6", mew=0)
ax.plot(hour, trend_filter(y, best), color="black", lw=1.2)
save(fig, "traffic-fit")

fig, ax = hours_axes()
ax.plot(hour, y, "o", ms=2, color="black", mew=0)
save(fig, "speed")

# histogram of the 30 true coefficients
s = open("fig/ridge_beta.svg").read()
box = [list(map(float, re.findall(r"[\d.]+", d))) for d in re.findall(r'd="([^"]*)" fill="#bebebe"', s)]
top = np.array([b[3] if len(b) > 3 else b[1] for b in box])
count = np.rint((top - 81.52) / ((499.52 - 81.52) / 7)).astype(int)
print("counts", count.tolist(), count.sum())
fig, ax = plt.subplots(figsize=(5.5, 2), layout="constrained")
ax.bar(np.arange(20) * 0.05, count, width=0.05, align="edge", color="0.75", edgecolor="black", lw=0.6)
ax.set(xlabel="True coefficient", ylabel="Number of coefficients", xlim=(-0.01, 1.01))
save(fig, "ridge-beta")


def panel(name, lim):
    # the same axes box in all three, with room above for the bridge legend
    fig = plt.figure(figsize=(1.8, 2.15))
    ax = fig.add_axes((0.2, 0.17, 0.77, 0.77 * 1.8 / 2.15))
    ax.set(xlim=(-lim, lim), ylim=(-lim, lim), xticks=[-1, 0, 1], yticks=[-1, 0, 1])
    ax.set_xlabel(r"$\theta_1$")
    ax.set_ylabel(r"$\theta_2$", labelpad=0)
    return fig, ax


t = np.linspace(0, 2 * np.pi, 2001)
fig, ax = panel("bridge", 1.55)
for a, ls in ((0.5, "-"), (1, "--"), (1.5, "-."), (2, ":")):
    c, s_ = np.cos(t), np.sin(t)
    ax.plot(np.sign(c) * abs(c) ** (2 / a), np.sign(s_) * abs(s_) ** (2 / a), color="black", lw=1, ls=ls,
            label=rf"$\alpha$={a}")
ax.set_ylim(-1.55, 1.55)
ax.legend(frameon=False, ncol=2, loc="lower center", bbox_to_anchor=(0.45, 0.97), handlelength=1.8,
          columnspacing=0.6, handletextpad=0.3)
save(fig, "ball-bridge")

# horseshoe, tau = 0.3: phi(x) + phi(y) = 0, that is log(1+2tau^2/x^2) log(1+2tau^2/y^2) = 1
k = 2 * 0.3**2
x = np.logspace(-9, np.log10(1.55), 3000)
with np.errstate(over="ignore"):
    yy = np.sqrt(k / np.expm1(1 / np.log1p(k / x**2)))
fig, ax = panel("horseshoe", 1.55)
for sx in (-1, 1):
    for sy in (-1, 1):
        ax.plot(sx * x, sy * yy, color="black", lw=1, ls="-")
save(fig, "ball-horseshoe")

# Cauchy: log(1+x^2) + log(1+y^2) = 1
r = np.sqrt(np.e - 1)
x = r * np.cos(np.linspace(0, np.pi, 1001))
yy = np.sqrt(np.maximum(np.e / (1 + x**2) - 1, 0))
fig, ax = panel("cauchy", 1.55)
ax.plot(np.r_[x, x[::-1]], np.r_[yy, -yy[::-1]], color="black", lw=1, ls="-")
save(fig, "ball-cauchy")
