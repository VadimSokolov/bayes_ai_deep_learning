"""Field plan of a split-plot design: irrigation on whole plots, fertilizer on the subplots within each."""
from box import Rectangle, FILL, INK, canvas, save, plt

fig, ax = canvas(4.4, 1.75)
plots = [('flood', 'XY'), ('drip', 'YX'), ('drip', 'XY'), ('flood', 'YX')]
for k, (water, fert) in enumerate(plots):
    x = 0.08 + 1.09 * k
    ax.text(x + 0.48, 1.62, f'Whole plot {k + 1}', ha='center', va='center', fontsize=8, color=INK)
    ax.text(x + 0.48, 1.45, f'Irrigation: {water}', ha='center', va='center', fontsize=8, color=INK)
    for j, f in enumerate(fert):
        ax.add_patch(Rectangle((x + 0.48 * j, 0.1), 0.48, 1.2, fc=FILL if water == 'drip' else 'white', ec=INK, lw=0.6))
        ax.text(x + 0.48 * j + 0.24, 0.7, f, ha='center', va='center', fontsize=9, color=INK)
    ax.add_patch(Rectangle((x, 0.1), 0.96, 1.2, fc='none', ec=INK, lw=1.8))
save(fig, '05-ab-split-plot')
