"""ELMo, GPT and BERT: which inputs each representation can use. Redrawn from fig/bert_elmo_gpt_architecture.png with larger text and dark lines."""
from box import *

W, H = 5.5, 2.3
fig, ax = canvas(W, H)


def node(x, y, r=0.11, fill='white'):
    ax.add_patch(matplotlib.patches.Circle((x, y), r, fc=fill, ec=INK, lw=0.9, zorder=2))


for k, (name, note) in enumerate([('ELMo', 'Bidirectional LSTM'), ('GPT', 'Transformer decoder\n(masked, left to right)'), ('BERT', 'Transformer encoder\n(bidirectional, all to all)')]):
    xs = [0.35 + 1.9 * k + 0.5 * i for i in range(3)]
    ax.text(xs[1], 2.2, name, ha='center', va='center', fontsize=9, color=INK, weight='bold')
    ax.text(xs[1], 0.14, note, ha='center', va='center', fontsize=7.5, color=INK, linespacing=1.3)
    for i, x in enumerate(xs):
        node(x, 0.58), node(x, 1.92)
        ax.text(x, 0.39, f'$x_{i + 1}$', ha='center', va='center', fontsize=8.5, color=INK)
    if k == 0:
        for i, x in enumerate(xs):
            node(x, 1.07, 0.085, FILL), node(x, 1.42, 0.085, '#BBBBBB')
            arrow(ax, (x, 0.69), (x, 0.985)), arrow(ax, (x, 1.505), (x, 1.81))
            arrow(ax, (x + 0.06, 0.67), (x + 0.07, 1.37), bend=0.3)  # input to the backward LSTM
            arrow(ax, (x - 0.07, 1.12), (x - 0.06, 1.83), bend=-0.3)  # forward LSTM to the output
        for a, b in zip(xs[:-1], xs[1:]):
            arrow(ax, (a + 0.085, 1.07), (b - 0.085, 1.07))
            arrow(ax, (b - 0.085, 1.42), (a + 0.085, 1.42))
    else:
        for x in xs:
            box(ax, x, 1.32, 0.3, 0.22, '')
            arrow(ax, (x, 1.43), (x, 1.81))
        for i, a in enumerate(xs):
            for j, b in enumerate(xs):
                if k == 2 or i <= j:
                    arrow(ax, (a, 0.69), (b, 1.21))
save(fig, '23-nlp-contextual')
