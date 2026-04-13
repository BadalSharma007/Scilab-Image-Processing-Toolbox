"""
generate_demo.py
Generates before/after demo images for histeq, medfilt2, and edge.
Run: python3 generate_demo.py
"""

import numpy as np
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
import matplotlib.gridspec as gridspec
import os

# ── reuse the algorithm implementations from verify_all.py ──────────────────
from scipy.ndimage import correlate

def histeq(I, n=256):
    I = np.array(I, dtype=np.float64)
    I = np.clip(np.round(I), 0, 255)
    rows, cols = I.shape
    N = rows * cols
    hist = np.array([np.sum(I == k) for k in range(256)], dtype=float)
    cdf = np.cumsum(hist)
    nz = np.where(cdf > 0)[0]
    if not len(nz): return I
    cdf_min = cdf[nz[0]]
    denom = N - cdf_min
    if denom == 0: return I
    lut = np.clip(np.round((cdf - cdf_min) / denom * 255), 0, 255).astype(int)
    return lut[I.astype(int).ravel()].reshape(rows, cols).astype(np.uint8)

def medfilt2(I, domain=(3,3), padopt='zeros'):
    I = np.array(I, dtype=np.float64)
    m, n = domain
    pr, pc = m//2, n//2
    rows, cols = I.shape
    mode = 'constant' if padopt == 'zeros' else 'reflect'
    pad_kw = dict(constant_values=0) if padopt == 'zeros' else {}
    I_pad = np.pad(I, ((pr,pr),(pc,pc)), mode=mode, **pad_kw)
    J = np.zeros((rows, cols))
    for i in range(rows):
        for j in range(cols):
            J[i,j] = np.median(I_pad[i:i+m, j:j+n])
    return J.astype(np.uint8)

def edge_detect(I, method='sobel', thresh=None):
    I = np.array(I, dtype=np.float64)
    if I.max() > 1: I = I / 255.0
    kernels = {
        'sobel':   (np.array([[-1,0,1],[-2,0,2],[-1,0,1]],dtype=float),
                    np.array([[-1,-2,-1],[0,0,0],[1,2,1]],dtype=float)),
        'prewitt': (np.array([[-1,0,1],[-1,0,1],[-1,0,1]],dtype=float),
                    np.array([[-1,-1,-1],[0,0,0],[1,1,1]],dtype=float)),
        'roberts': (np.array([[1,0],[0,-1]],dtype=float),
                    np.array([[0,1],[-1,0]],dtype=float)),
    }
    Kx, Ky = kernels[method]
    Gx = correlate(I, Kx, mode='mirror')
    Gy = correlate(I, Ky, mode='mirror')
    G = np.sqrt(Gx**2 + Gy**2)
    if thresh is None:
        t = G.mean() + 0.4*G.std()
        t = max(t, G.max()*0.05)
        t = min(t, G.max()*0.90)
        thresh = t
    return (G > thresh).astype(np.uint8) * 255

# ── helpers ──────────────────────────────────────────────────────────────────
def save(fig, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    fig.savefig(path, dpi=150, bbox_inches='tight', facecolor='#0d1117')
    plt.close(fig)
    print(f"  saved → {path}")

DARK  = '#0d1117'
PANEL = '#161b22'
WHITE = '#e6edf3'
ACCENT= '#58a6ff'

def styled_fig(ncols, title):
    fig, axes = plt.subplots(1, ncols, figsize=(5*ncols, 5))
    fig.patch.set_facecolor(DARK)
    fig.suptitle(title, color=ACCENT, fontsize=15, fontweight='bold', y=1.02)
    for ax in (axes if ncols > 1 else [axes]):
        ax.set_facecolor(PANEL)
        ax.tick_params(colors=WHITE)
        for spine in ax.spines.values():
            spine.set_edgecolor('#30363d')
    return fig, axes

# ─────────────────────────────────────────────────────────────────────────────
# 1. HISTEQ DEMO
# ─────────────────────────────────────────────────────────────────────────────
print("Generating histeq demo...")
np.random.seed(0)
# Synthetic low-contrast "face-like" gradient image (values 60–130 only)
xx, yy = np.meshgrid(np.linspace(0,1,128), np.linspace(0,1,128))
I_dark = (60 + 70*(0.4*np.sin(8*xx)*np.cos(6*yy) +
                   0.3*np.exp(-((xx-0.5)**2+(yy-0.5)**2)/0.05) +
                   0.3*(xx+yy))).astype(np.uint8)
J_eq   = histeq(I_dark)

fig, axes = styled_fig(3, "histeq — Histogram Equalization")
axes[0].imshow(I_dark, cmap='gray', vmin=0, vmax=255)
axes[0].set_title("Original\n(low contrast)", color=WHITE, fontsize=11)
axes[0].axis('off')

axes[1].imshow(J_eq, cmap='gray', vmin=0, vmax=255)
axes[1].set_title("After histeq\n(full dynamic range)", color=WHITE, fontsize=11)
axes[1].axis('off')

# Histogram comparison
ax_h = axes[2]
ax_h.set_facecolor(PANEL)
hist_in  = np.histogram(I_dark.ravel(), bins=64, range=(0,255))[0]
hist_out = np.histogram(J_eq.ravel(),  bins=64, range=(0,255))[0]
bins = np.linspace(0,255,64)
ax_h.bar(bins, hist_in,  width=4, alpha=0.6, color='#ff7b72', label='Original')
ax_h.bar(bins, hist_out, width=4, alpha=0.6, color=ACCENT,   label='Equalised')
ax_h.set_title("Histogram Comparison", color=WHITE, fontsize=11)
ax_h.set_xlabel("Pixel Intensity", color=WHITE); ax_h.set_ylabel("Count", color=WHITE)
ax_h.tick_params(colors=WHITE); ax_h.legend(facecolor=PANEL, labelcolor=WHITE)
for spine in ax_h.spines.values(): spine.set_edgecolor('#30363d')

save(fig, "demo_images/histeq_demo.png")

# ─────────────────────────────────────────────────────────────────────────────
# 2. MEDFILT2 DEMO
# ─────────────────────────────────────────────────────────────────────────────
print("Generating medfilt2 demo...")
# Clean gradient image
base = np.zeros((100,100), dtype=np.uint8)
for i in range(100):
    base[i, :] = int(i * 2.5)   # horizontal gradient 0→250

# Add salt-and-pepper noise
noisy = base.copy().astype(float)
rng = np.random.default_rng(42)
sp_mask = rng.random(noisy.shape)
noisy[sp_mask < 0.08]  = 0    # pepper
noisy[sp_mask > 0.92]  = 255  # salt
noisy = noisy.astype(np.uint8)

filtered_3 = medfilt2(noisy, (3,3))
filtered_5 = medfilt2(noisy, (5,5))

fig, axes = styled_fig(4, "medfilt2 — 2D Median Filtering (Salt & Pepper Removal)")
imgs   = [base, noisy, filtered_3, filtered_5]
titles = ["Clean Image", "Noisy (16% S&P)", "medfilt2 [3×3]", "medfilt2 [5×5]"]
for ax, img, ttl in zip(axes, imgs, titles):
    ax.imshow(img, cmap='gray', vmin=0, vmax=255)
    ax.set_title(ttl, color=WHITE, fontsize=10)
    ax.axis('off')

save(fig, "demo_images/medfilt2_demo.png")

# ─────────────────────────────────────────────────────────────────────────────
# 3. EDGE DETECTION DEMO
# ─────────────────────────────────────────────────────────────────────────────
print("Generating edge demo...")
# Synthetic geometric image
img = np.zeros((120,120), dtype=np.float64)
img[20:100, 20:100] = 200   # white square
img[40:80,  40:80]  = 80    # inner grey square
img[55:65,  10:110] = 255   # horizontal bar
img[10:110, 55:65]  = 255   # vertical bar

BW_sobel   = edge_detect(img, 'sobel')
BW_prewitt = edge_detect(img, 'prewitt')
BW_roberts = edge_detect(img, 'roberts')

fig, axes = styled_fig(4, "edge — Edge Detection (Sobel | Prewitt | Roberts)")
pairs = [(img, "Original Image"), (BW_sobel, "Sobel"), (BW_prewitt, "Prewitt"), (BW_roberts, "Roberts")]
for ax, (im, ttl) in zip(axes, pairs):
    cmap = 'gray' if ttl == "Original Image" else 'binary_r'
    ax.imshow(im, cmap='gray', vmin=0, vmax=255)
    ax.set_title(ttl, color=WHITE, fontsize=11)
    ax.axis('off')

save(fig, "demo_images/edge_demo.png")

# ─────────────────────────────────────────────────────────────────────────────
# 4. COMBINED SUMMARY CARD
# ─────────────────────────────────────────────────────────────────────────────
print("Generating summary card...")
fig = plt.figure(figsize=(16, 5), facecolor=DARK)
gs  = gridspec.GridSpec(1, 3, figure=fig, wspace=0.35)

# Panel A — histeq
ax_a = fig.add_subplot(gs[0])
ax_a.imshow(np.hstack([I_dark, np.ones((128,4),dtype=np.uint8)*80, J_eq]),
            cmap='gray', vmin=0, vmax=255)
ax_a.set_title("histeq\nOriginal  →  Equalised", color=ACCENT, fontsize=12, fontweight='bold')
ax_a.axis('off'); ax_a.set_facecolor(PANEL)

# Panel B — medfilt2
ax_b = fig.add_subplot(gs[1])
ax_b.imshow(np.hstack([noisy, np.ones((100,4),dtype=np.uint8)*80, filtered_3]),
            cmap='gray', vmin=0, vmax=255)
ax_b.set_title("medfilt2\nNoisy  →  Filtered [3×3]", color=ACCENT, fontsize=12, fontweight='bold')
ax_b.axis('off'); ax_b.set_facecolor(PANEL)

# Panel C — edge
ax_c = fig.add_subplot(gs[2])
ax_c.imshow(np.hstack([img.astype(np.uint8),
                        np.ones((120,4),dtype=np.uint8)*80,
                        BW_sobel]),
            cmap='gray', vmin=0, vmax=255)
ax_c.set_title("edge (Sobel)\nOriginal  →  Edges", color=ACCENT, fontsize=12, fontweight='bold')
ax_c.axis('off'); ax_c.set_facecolor(PANEL)

fig.suptitle("Scilab Image Processing Toolbox — Implementation Demo",
             color=WHITE, fontsize=14, fontweight='bold', y=1.04)
save(fig, "demo_images/summary_card.png")

print("\nAll images saved to demo_images/")
