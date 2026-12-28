"""Schematic cross-attention weights of one head (illustrative numbers, the same as in the text), as a grey heat map."""
import os
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt

plt.style.use('code/book.mplstyle')
W = [[0.85, 0.10, 0.03, 0.02], [0.08, 0.80, 0.10, 0.02], [0.05, 0.15, 0.75, 0.05]]
fig, ax = plt.subplots(figsize=(4.4, 2.2))
ax.imshow(W, cmap='Greys', vmin=0, vmax=1, aspect='auto')
for i, row in enumerate(W):
    for j, w in enumerate(row):
        ax.text(j, i, f'{w:.2f}', ha='center', va='center', fontsize=8.5, color='white' if w > 0.5 else 'black')
ax.set_xticks(range(4), ['The', 'cat', 'sleeps', '<EOS>'])
ax.set_yticks(range(3), ['Le', 'chat', 'dort'])
ax.xaxis.tick_top(), ax.xaxis.set_label_position('top')
ax.set_xlabel('Source (keys, values)'), ax.set_ylabel('Target (queries)')
ax.tick_params(length=0)
for s in ax.spines.values():
    s.set_visible(True)
os.makedirs('fig/diagrams', exist_ok=True)
fig.savefig('fig/diagrams/23-nlp-cross-attention.png', dpi=400)
