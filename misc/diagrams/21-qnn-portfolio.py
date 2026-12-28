"""The two panels of the portfolio figure of chapter 21, from the model stated in the text."""
import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np

plt.style.use("code/book.mplstyle")

rf, mu, sigma, gamma, N = 0.05, 0.1, 0.25, 2, 200_000
z = np.sort(np.random.default_rng(21).standard_normal(N))  # shared by all weights
tau = np.linspace(0, 1, N)


def utility(w):
    return -np.exp(-gamma * ((1 - w) * rf + w * (mu + sigma * z)))


def panel(name, xlabel, ylabel):
    ax.set_xlabel(xlabel, fontsize=8)
    ax.set_ylabel(ylabel, fontsize=8)
    ax.tick_params(labelsize=7)
    ax.set_xticks(np.arange(0, 1.1, 0.2))
    for side in ("top", "right"):
        ax.spines[side].set_visible(False)
    fig.savefig(f"fig/diagrams/21-qnn-portfolio-{name}.png", dpi=400)


fig, ax = plt.subplots(figsize=(2.7, 2.2), layout="constrained")
level = np.linspace(0.0025, 0.9975, 399)
ax.plot(level, np.quantile(utility(0.1), level), color="black", lw=1.5)
panel("quantile", r"Probability level $\tau$", "Utility $Z$")

weight = np.arange(1, 21) / 20
integral = [np.trapezoid(utility(w), tau) for w in weight]
grid = np.linspace(0.02, 1, 200)
exact = -np.exp(-gamma * ((1 - grid) * rf + grid * mu) + 0.5 * (gamma * grid * sigma) ** 2)

fig, ax = plt.subplots(figsize=(2.7, 2.2), layout="constrained")
ax.plot(grid, exact, color="black", lw=1.2, label="closed form")
ax.plot(weight, integral, "o", color="black", ms=3.2, label="quantile integral")
ax.axvline(0.4, color="black", ls="--", lw=0.8)
ax.legend(loc="lower left", bbox_to_anchor=(0.42, 0.0), fontsize=7, frameon=False, borderaxespad=0.2, handlelength=1.6)
panel("utility", r"Portfolio weight $\omega$", "Expected utility")

best = int(np.argmax(integral))
print(weight[best], round(integral[best], 4), np.round(np.array(integral)[[0, 7, 19]], 4))
