"""Days from launch to one million and to 100 million users. Read from the chart by Kyle Hailey (fig/chatgpt-growth.png): the points sit at the
round values below. ChatGPT reached 100 million in about two months (the estimate in the text); the chart has it at about 40 days."""
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
plt.style.use('code/book.mplstyle')
Y, M = 365.25, 30.4
D = [('Netflix', 3.5 * Y, 10 * Y), ('Twitter', 2 * Y, 5 * Y), ('Facebook', 10 * M, 4.5 * Y), ('Spotify', 5 * M, 4.5 * Y), ('Instagram', 2.5 * M, 2.5 * Y), ('ChatGPT', 5, 2 * M)]
fig, ax = plt.subplots(figsize=(4.4, 1.9))
for i, (n, a, b) in enumerate(D):
    c = '#D9622B' if n == 'ChatGPT' else '#17508A'
    ax.plot([a, b], [i, i], color='#B3B3B3', lw=1.2, ls='-', marker='', zorder=1)
    ax.plot([a], [i], 'o', mfc='white', mec=c, mew=1.3, ms=6, ls='', zorder=2, label='1 million users' if i == 0 else None)
    ax.plot([b], [i], 'o', mfc=c, mec=c, ms=6, ls='', zorder=2, label='100 million users' if i == 0 else None)
ax.set_yticks(range(len(D)), [d[0] for d in D]), ax.tick_params(axis='y', length=0), ax.spines['left'].set_visible(False)
ax.set_xscale('log'), ax.set_xlim(3, 6000), ax.set_ylim(-0.6, 5.6)
ax.set_xticks([7, M, Y, 2 * Y, 5 * Y, 10 * Y], ['1 week', '1 month', '1 year', '2', '5', '10 years']), ax.set_xticks([], minor=True)
ax.set_xlabel('Time since launch (logarithmic scale)')
ax.legend(loc='lower left', handletextpad=0.2, borderaxespad=0.1)
fig.savefig('fig/diagrams/00-intro-adoption.png', dpi=400)
