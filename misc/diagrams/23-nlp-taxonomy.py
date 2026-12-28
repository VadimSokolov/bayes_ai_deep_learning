"""Representations, architectures and tasks: the boxes and links of fig/mermaid/23-nlp-taxonomy.mmd, reordered so that the lines can be followed. Links of the Transformers are solid, the others dashed."""
from box import *

W, H = 5.5, 3.45
fig, ax = canvas(W, H)
ax.set_ylim(0.55, 0.55 + H)  # no empty band below the lowest box
reps = {'P1': ('Word2Vec/GloVe', 3.05), 'P2': ('BERT/RoBERTa', 1.75), 'P3': ('GPT/T5', 0.95)}
arch = {'A1': ('MLPs', 3.4), 'A2': ('CNNs', 3.0), 'A3': ('RNNs', 2.6), 'A5': ('Attention', 2.1), 'A4': ('Transformers', 1.05)}
tasks = [('Sequence-level tasks', [('S1', 'Sentiment analysis', 3.6), ('S2', 'Text classification', 3.31), ('S3', 'Natural language inference', 3.02), ('S4', 'Semantic similarity', 2.73)]),
         ('Token-level tasks', [('T2', 'Part-of-speech tagging', 2.19), ('T3', 'Question answering', 1.90), ('T1', 'Named entity recognition', 1.61)]),
         ('Sequence-to-sequence tasks', [('G1', 'Machine translation', 1.07), ('G2', 'Text summarization', 0.78)])]
links = 'P1-A1 P1-A2 P1-A3 P2-A4 P2-A5 P3-A4 A1-S1 A1-S3 A2-S1 A2-S2 A3-S1 A3-S3 A3-T2 A4-S1 A4-S2 A4-S3 A4-S4 A4-T1 A4-T2 A4-T3 A4-G1 A4-G2 A5-S3 A5-S4 A5-T3'.split()
left, right = {}, {}
for key, (name, y) in reps.items():
    box(ax, 0.6, y, 1.1, 0.26, name, size=8)
    right[key] = (1.15, y)
for key, (name, y) in arch.items():
    box(ax, 2.15, y, 0.95, 0.26, name, size=8)
    left[key], right[key] = (1.675, y), (2.625, y)
for title, items in tasks:
    ax.text(4.6, items[0][2] + 0.24, title, ha='center', va='center', fontsize=8, color=INK, weight='bold')
    for key, name, y in items:
        box(ax, 4.6, y, 1.7, 0.23, name, size=8)
        left[key] = (3.75, y)
for x, name in [(0.6, 'Representations'), (2.15, 'Architectures')]:
    ax.text(x, 3.84, name, ha='center', va='center', fontsize=8, color=INK, weight='bold')
for link in links:
    a, b = link.split('-')
    arrow(ax, right[a], left[b], dash=a != 'A4' and a[0] == 'A')
save(fig, '23-nlp-taxonomy')
