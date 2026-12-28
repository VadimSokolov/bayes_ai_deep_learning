"""Returns of four stock indexes on 24 August 2015 in standard deviations. The values are read off the chart '"Black Monday" returns' of The Economist (data: Thomson Reuters)."""
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt

plt.style.use('code/book.mplstyle')
names = ['FTSE 100', 'S&P 500', 'Shanghai Composite', 'Nikkei 225']
sds = [4.2, 3.45, 3.2, 3.0]
fig, ax = plt.subplots(figsize=(4.0, 1.5), layout='constrained')
ax.barh(names, sds, height=0.62, color=['0.78', '0.78', '0.35', '0.78'])
ax.invert_yaxis()
ax.set_xlim(0, 5)
ax.spines['left'].set_visible(False)
ax.tick_params(axis='y', length=0)
ax.grid(axis='x', color='white', lw=0.8)
ax.set_xlabel('Standard deviations away from the average daily return')
fig.savefig('fig/diagrams/01-prob-black-monday.png', dpi=400, facecolor='white')
