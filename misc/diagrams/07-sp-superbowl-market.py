"""Super Bowl XLVII: probability that the Ravens win and contracts traded, about one point a minute. The numbers of readings/superbowl.csv were read off
the first drawing of this figure, on which the clock also runs through the half time and the blackout."""
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt

plt.style.use('code/book.mplstyle')
step, win, traded = np.loadtxt('misc/diagrams/readings/superbowl.csv', delimiter=',', skiprows=1, unpack=True)
RAVENS = {8: ('7-0', 0, 5), 46: ('14-3', -4, 5), 74: ('21-3', 0, 5), 117: ('28-6', 0, 5), 203: ('31-23', 0, 6), 225: ('34-29', 0, 5)}
NINERS = {23: ('7-3', 5, -19), 81: ('21-6', 2, -11), 166: ('28-13', 0, -11), 178: ('28-20', -15, -4), 189: ('28-23', 15, -5),
          210: ('31-29', 4, -11), 248: ('34-31', -3, 5)}
QUARTERS = {31: 'End of Q1', 84: 'End of Q2', 117: 'Start of Q3', 197: 'End of Q3', 248: 'End of Q4'}

fig, (a, c) = plt.subplots(2, 1, figsize=(5.5, 2.7), sharex=True, height_ratios=[3, 1], layout='constrained')
for ax in (a, c):
    for x0, x1 in ((84, 117), (127, 156)):
        ax.axvspan(x0, x1, color='0.93', lw=0)
    for x in QUARTERS:
        ax.axvline(x, color='0.6', lw=0.5, ls=':')
a.axhline(50, color='0.75', lw=0.6, ls='-', zorder=1)
a.plot(step, win, color='black', lw=1.1, ls='-')
for scores, fill in ((RAVENS, 'black'), (NINERS, 'white')):
    for k, (label, dx, dy) in scores.items():
        a.plot(k, win[k], 'o', ms=4, mfc=fill, mec='black', mew=0.8, zorder=4)
        a.annotate(label, (k, win[k]), xytext=(dx, dy), textcoords='offset points', ha='center', fontsize=7)
a.annotate('49ers, first and goal', (233, 32), xytext=(-5, 0), textcoords='offset points', ha='right', va='center', fontsize=7,
           bbox=dict(fc='white', ec='none', pad=1))
a.text(100.5, 5, 'Half time', ha='center', fontsize=7)
a.text(141.5, 5, 'Blackout', ha='center', fontsize=7)
a.plot([], [], 'o', ms=4, color='black', label='Ravens score')
a.plot([], [], 'o', ms=4, mfc='white', mec='black', mew=0.8, label='49ers score')
a.legend(loc='lower left', handletextpad=0.1, frameon=True, facecolor='white', edgecolor='none', framealpha=1)
a.set(ylim=(0, 108), yticks=range(0, 101, 20), ylabel='Ravens win (%)')
a.spines['left'].set_bounds(0, 100)
c.vlines(step, 0, traded, color='0.25', lw=0.9)
c.annotate('24,550 on fourth and five', (241, 25.2), xytext=(190, 25.2), ha='right', va='center', fontsize=7,
           arrowprops=dict(arrowstyle='-', lw=0.5, shrinkA=1, shrinkB=0))
c.set(ylim=(0, 28), yticks=(0, 10, 20), ylabel='Contracts\n(thousands)', xlim=(-2, 250))
c.set_xticks(list(QUARTERS), list(QUARTERS.values()))
fig.savefig('fig/diagrams/07-sp-superbowl-market.png', dpi=400, facecolor='white')
