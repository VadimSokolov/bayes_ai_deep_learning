# Code of chapter: Theory of Deep Learning
# Every Python chunk of the chapter in book order, including the ones the book does not print. Chunks the book does not run are commented out.
# Run from the book folder: python code/19-theorydl.py. Data are read from the data folder.
# Packages: matplotlib, numpy

# ---- Double Descent Demonstration Using Polynomial Regression --------------

# [global-setup]
import numpy as np
import numpy.random as rand
import numpy.linalg as la
import matplotlib.pyplot as plt
plt.style.use("code/book.mplstyle")

# Set random seed for reproducibility
np.random.seed(42)
# Functions
def sin(x): 
    return np.sin(5*x)

n = 20  # number of samples
sigma = 0.3  # stdev of noise
a = -1
b = 1  # range of x values
# Legendre polynomial basis
G = np.polynomial.legendre.legvander

# Initialize data
ground_truth = sin
x = np.linspace(a, b, n)
y = ground_truth(x) + sigma * np.random.normal(size=n)
xdense = np.linspace(a, b, 100)
ygt = ground_truth(xdense)

def fit(d):
    betaHat = la.pinv(G(x, d)).dot(y)
    mseos = np.mean((G(xdense, d).dot(betaHat) - ygt)**2)
    mseis = np.mean((G(x, d).dot(betaHat) - y)**2)
    return betaHat, mseos, mseis

def poly(pts, beta, d):
    return G(pts, d).dot(beta)

def run(d, ax):
    """Compute the regressor for degree d, and plot the solution."""
    betaHat, mseos, mseois = fit(d)
    ax.plot(xdense, ygt, color='0.55', ls='--', lw=1.2, label='truth')
    ax.scatter(x, y, s=14, facecolors='none', edgecolors='black', linewidths=0.7, label='samples', zorder=3)
    ax.plot(xdense, poly(xdense, betaHat, d), color='black', ls='-', lw=1.2, label='model')
    ax.set_ylim(-2, 2)
    ax.set_xticks([-1, 0, 1])
    ax.set_yticks([-2, 0, 2])
    ax.set_title('degree %d: test %.2f, training %.2f' % (d, mseos, mseois), fontsize=8)

# [fig-double-descent-grid]
# Create 2x2 subplot grid
fig, axes = plt.subplots(2, 2, figsize=(5.5, 3.4))

# Plot each degree in its respective subplot
run(1, axes[0, 0])   # Top left
run(5, axes[0, 1])   # Top right  
run(20, axes[1, 0])  # Bottom left
run(50, axes[1, 1])  # Bottom right

handles, labels = axes[0, 0].get_legend_handles_labels()
fig.legend(handles, labels, loc='outside lower center', ncol=3)
plt.show()

# [fig-mse-curve]
# Generate MSE data for different polynomial degrees
nd = 51
mse1 = np.zeros(nd)  # Test MSE
mse2 = np.zeros(nd)  # Train MSE

for d in range(1, nd):
    betaHat, mseos, mseois = fit(d)
    mse1[d] = mseos
    mse2[d] = mseois
fig, ax1 = plt.subplots()
ax1.set_xlabel('Polynomial Degree')
ax1.set_ylabel('log10(Test MSE)')
ln1 = ax1.plot(range(1, nd), np.log10(mse1[1:]), color='black', ls='-', label='test (left axis)')
ax1.axvline(19, color='0.5', ls=':', lw=0.8)

ax2 = ax1.twinx()
ax2.set_ylabel('log10(Train MSE)', labelpad=9)
ln2 = ax2.plot(range(1, nd), np.log10(mse2[1:]), color='0.35', linestyle='--', label='training (right axis)')

# Combined legend with no box
lns = ln1 + ln2
labs = [l.get_label() for l in lns]
ax1.legend(lns, labs, loc='upper right', frameon=False)

ax2.spines['right'].set_visible(True)
