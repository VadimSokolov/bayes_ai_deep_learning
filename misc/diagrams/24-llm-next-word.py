# Redraws the stored figure of the chunk fig-next-word-logprob (24-llm.qmd). The ten probabilities were read off the vector line of the earlier stored PDF; the top five equal those in results/24-llm/next-word-suggestions.txt. Run from the book folder.
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np

plt.style.use("code/book.mplstyle")
plt.rcParams["pdf.fonttype"] = 42
words = ["learn", "help", "augment", "analyze", "process", "think", "enhance", "automate", "provide", "assist"]
logp = [-0.5572, -1.2696, -1.3442, -1.4121, -1.4732, -1.4732, -1.4868, -1.4935, -1.5682, -1.6496]
fig, ax = plt.subplots(figsize=(5.5, 2.6))
ax.plot(range(10), logp, marker="o", color="0.35", markerfacecolor="black", markeredgecolor="black", linestyle="-", linewidth=1)
ax.set_xticks(range(10), words, rotation=45, ha="right")
ax.set_ylim(-1.8, -0.4)
ax.set_xlabel("Next token")
ax.set_ylabel("log10 probability")
for ext in ("pdf", "png"):
    fig.savefig(f"results/24-llm/fig-next-word-logprob-1.{ext}")
print(np.round(10 ** np.array(logp), 3), round(float(sum(10 ** np.array(logp))), 3))
