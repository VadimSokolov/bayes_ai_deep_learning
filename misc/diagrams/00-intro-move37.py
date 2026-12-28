"""The position after move 37 of game two, AlphaGo (black) against Lee Sedol, 10 March 2016. The stones are read from fig/move37.jpeg: 19 black and 18 white."""
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
B = 'J17 C16 E16 O16 Q16 R15 P10 C6 D5 Q5 B4 C4 K4 N4 P4 B3 D3 O3 D2'.split()
W = 'Q14 R14 C13 Q11 D10 C7 B6 R6 B5 C5 R5 D4 E4 R4 C3 F3 P3 Q3'.split()
assert len(B) + len(W) == 37
xy = lambda s: ('ABCDEFGHJKLMNOPQRST'.index(s[0]), int(s[1:]) - 1)
fig = plt.figure(figsize=(2.5, 2.5)); ax = fig.add_axes([0, 0, 1, 1]); ax.set_aspect('equal'); ax.axis('off')
ax.set_xlim(-0.7, 18.7), ax.set_ylim(-0.7, 18.7)
for k in range(19):
    lw = 0.9 if k in (0, 18) else 0.45
    ax.plot([k, k], [0, 18], color='#555555', lw=lw, zorder=1), ax.plot([0, 18], [k, k], color='#555555', lw=lw, zorder=1)
ax.plot([3, 3, 3, 9, 9, 9, 15, 15, 15], [3, 9, 15] * 3, 'o', color='#555555', ms=1.8, zorder=1)
for s in B:
    ax.add_patch(plt.Circle(xy(s), 0.47, fc='#1A1A1A', ec='#1A1A1A', lw=0.5, zorder=2))
for s in W:
    ax.add_patch(plt.Circle(xy(s), 0.47, fc='white', ec='#1A1A1A', lw=0.7, zorder=2))
x, y = xy('P10')
ax.add_patch(plt.Circle((x, y), 0.80, fc='#1A1A1A', ec='#D9622B', lw=1.8, zorder=3))
ax.text(x, y - 0.03, '37', color='white', ha='center', va='center', fontsize=8, weight='bold', family='Helvetica', zorder=4)
fig.savefig('fig/diagrams/00-intro-move37.png', dpi=400, facecolor='white')
