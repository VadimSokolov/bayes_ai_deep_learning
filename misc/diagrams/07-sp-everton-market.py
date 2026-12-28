"""Probabilities of the three results during Everton against West Ham, 5 March 2016. The numbers of readings/everton.csv were read off the first
drawing of this figure; a minute that stands there twice is a goal, before and after. The events stand at the minutes used in 07-sp-implied-vol.py."""
import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt

plt.style.use('code/book.mplstyle')
t, ham, draw, everton = np.loadtxt('misc/diagrams/readings/everton.csv', delimiter=',', skiprows=1, unpack=True)
fig, ax = plt.subplots(figsize=(4.7, 2.7), layout='constrained')
ax.stackplot(t, ham, draw, everton, colors=['0.35', '0.93', '0.68'], lw=0)
events = [(13, 'Goal E'), (34, 'Red card E'), (45, 'Half time'), (56, 'Goal E'), (78, 'Goal W'), (81, 'Goal W'), (89, 'Goal W')]
for i, (m, label) in enumerate(events):
    ax.plot([m, m], [0, 101], color='black', lw=0.5, ls=':')
    ax.text(m + (-1.2 if i == 4 else 1.2 if i == 5 else 0), 103, label, rotation=90, ha='center', va='bottom', fontsize=7)
ax.text(22, 86, 'Everton wins', ha='center', va='center')
ax.text(22, 16, 'Draw', ha='center', va='center')
ax.text(22, 4.7, 'West Ham wins', ha='center', va='center', color='white')
ax.set(xlim=(0, 90), ylim=(0, 100), xticks=range(0, 91, 15), yticks=range(0, 101, 20), xlabel='Minute', ylabel='Probability (%)')
ax.spines['left'].set_bounds(0, 100)
fig.savefig('fig/diagrams/07-sp-everton-market.png', dpi=400, facecolor='white')
