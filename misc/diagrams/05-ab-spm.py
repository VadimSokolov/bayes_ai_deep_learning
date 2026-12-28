"""Histograms of the pollution readings in Gujarat, redrawn from Figure 2 of Duflo, Greenstone, Pande and Ryan (2013).

The numbers are the readings in bins of 5 mg/Nm3 from 0 to 400, for 74 control and 69 treatment plants. They were read off the published figure, where
every bar is a whole number of readings; the counts add up to the shares printed there.
"""
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt

plt.style.use('code/book.mplstyle')
READINGS = {
    'control': (74, 0.7297, 0.1892,
                [0] * 16 + [1, 2, 2, 1, 1, 4, 9, 5, 4, 4, 10, 13, 8, 5, 2, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 1] + [0] * 33,
                [1, 0, 0, 1, 1, 0, 0, 2, 1, 0, 2, 0, 1, 0, 0, 1, 0, 1, 1, 0, 3, 0, 2, 2, 1, 2, 2, 1, 3, 2, 3, 4, 1, 1, 0, 2, 0, 2, 2, 1,
                 0, 1, 2, 0, 2, 1, 0, 2, 0, 1, 1, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 2, 0, 0, 0, 1, 0, 1, 1, 0, 0, 0, 0, 1, 1, 0, 0, 0, 1, 0]),
    'treatment': (69, 0.3913, 0.1449,
                  [0, 0, 0, 1, 1, 1, 1, 1, 0, 0, 0, 0, 1, 0, 2, 1, 0, 0, 1, 0, 1, 2, 2, 2, 4, 2, 2, 4, 9, 1, 2, 2, 1, 3, 2, 0, 3, 0, 1, 2,
                   1, 0, 1, 0, 0, 1, 0, 1, 2, 1, 0, 1, 0, 0, 1, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0],
                  [1, 2, 1, 2, 0, 3, 0, 0, 0, 0, 0, 1, 3, 1, 2, 3, 0, 2, 4, 5, 1, 0, 0, 1, 0, 2, 3, 1, 0, 3, 2, 1, 1, 2, 0, 0, 0, 2, 1, 0,
                   1, 1, 1, 0, 0, 1, 0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 1]),
}
edges = np.arange(80) * 5
for group, (n, audit_share, check_share, audits, checks) in READINGS.items():
    fig, axes = plt.subplots(2, 1, figsize=(2.7, 2.7), sharex=True, layout='constrained')
    for ax, name, share, counts in zip(axes, ('Audits', 'Backchecks'), (audit_share, check_share), (audits, checks)):
        assert len(counts) == 80 and sum(counts) <= n
        ax.axvspan(112.5, 150, color='0.87', lw=0)
        ax.bar(edges, 100 * np.array(counts) / n, width=5, align='edge', color='0.25', lw=0)
        ax.axvline(150, color='#D9622B', lw=1)
        ax.text(158, 18.2, f'Mass: {share:.4f}', fontsize=7.5, va='center')
        ax.set_title(name)
        ax.set(xlim=(-3, 403), ylim=(0, 20), yticks=range(0, 21, 5), xticks=range(0, 401, 100), ylabel='Percent')
    fig.savefig(f'fig/diagrams/05-ab-spm-{group}.png', dpi=400, facecolor='white')
