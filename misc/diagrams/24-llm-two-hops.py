"""Two steps of reasoning inside Claude for 'the capital of the state containing Dallas', after Lindsey et al. (2025)."""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from box import *

fig, ax = canvas(3.9, 1.95)
ax.text(0.05, 1.83, 'Prompt: the capital of the state containing Dallas is', ha='left', va='center', fontsize=8, color=INK)
for x, word in ((0.5, 'capital'), (1.45, 'state'), (2.4, 'Dallas')):
    box(ax, x, 1.48, 0.72, 0.26, word, size=8, fill='white')
box(ax, 0.98, 0.95, 1.2, 0.28, 'say a capital', size=8)
box(ax, 2.4, 0.95, 0.9, 0.28, 'Texas', size=8)
box(ax, 1.7, 0.45, 1.2, 0.28, 'say Austin', size=8)
box(ax, 3.4, 0.45, 0.72, 0.28, 'Austin', size=8, fill='white')
arrow(ax, (0.5, 1.35), (0.8, 1.09))
arrow(ax, (1.45, 1.35), (1.18, 1.09))
arrow(ax, (2.4, 1.35), (2.4, 1.09))
arrow(ax, (0.98, 0.81), (1.45, 0.59))
arrow(ax, (2.4, 0.81), (1.95, 0.59))
arrow(ax, (2.3, 0.45), (3.04, 0.45))
ax.text(0.05, 0.12, 'White: words of the prompt and of the answer. Grey: features inside the model.', ha='left', va='center', fontsize=7, color=INK)
save(fig, '24-llm-two-hops')
