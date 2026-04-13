"""
verify_all.py
Validates the logic of histeq, medfilt2, and edge (Scilab implementations)
by running equivalent Python/NumPy code against the same test cases.
"""

import numpy as np
from scipy.ndimage import median_filter, correlate

passed = 0
failed = 0

def check(cond, msg):
    global passed, failed
    if cond:
        print(f"  [PASS] {msg}")
        passed += 1
    else:
        print(f"  [FAIL] {msg}")
        failed += 1

# =============================================================================
# histeq
# =============================================================================
def histeq(I, n=256):
    """Histogram equalization — mirrors histeq.sci"""
    I = np.array(I, dtype=np.float64)
    I = np.clip(np.round(I), 0, 255)
    rows, cols = I.shape
    N = rows * cols
    L = n

    hist = np.zeros(256)
    for k in range(256):
        hist[k] = np.sum(I == k)

    cdf = np.cumsum(hist)
    nz = np.where(cdf > 0)[0]
    if len(nz) == 0:
        return I
    cdf_min = cdf[nz[0]]
    denom = N - cdf_min
    if denom == 0:
        return I

    lut = np.round((cdf - cdf_min) / denom * 255).astype(np.int32)
    lut = np.clip(lut, 0, 255)

    idx = I.astype(int).ravel()
    J = lut[idx].reshape(rows, cols)
    return J

# =============================================================================
# medfilt2
# =============================================================================
def medfilt2(I, domain=(3, 3), padopt='zeros'):
    """2D median filter — mirrors medfilt2.sci"""
    I = np.array(I, dtype=np.float64)
    m, n = domain
    pr, pc = m // 2, n // 2

    if padopt == 'zeros':
        mode = 'constant'
    elif padopt == 'symmetric':
        mode = 'mirror'
    else:
        raise ValueError(f"Unknown padopt: {padopt}")

    rows, cols = I.shape
    J = np.zeros((rows, cols))
    if padopt == 'zeros':
        I_pad = np.pad(I, ((pr, pr), (pc, pc)), mode='constant', constant_values=0)
    else:
        I_pad = np.pad(I, ((pr, pr), (pc, pc)), mode='reflect')

    for i in range(rows):
        for j in range(cols):
            neighbourhood = I_pad[i:i+m, j:j+n]
            J[i, j] = np.median(neighbourhood)
    return J

# =============================================================================
# edge
# =============================================================================
def correlate2d_same(I, K):
    """2D correlation with symmetric padding (avoids fake border edges)"""
    return correlate(I, K, mode='mirror')

def edge(I, method='sobel', thresh=None):
    """Edge detection — mirrors edge.sci"""
    I = np.array(I, dtype=np.float64)
    if I.max() > 1:
        I = I / 255.0

    kernels = {
        'sobel':   (np.array([[-1,0,1],[-2,0,2],[-1,0,1]], dtype=float),
                    np.array([[-1,-2,-1],[0,0,0],[1,2,1]], dtype=float)),
        'prewitt': (np.array([[-1,0,1],[-1,0,1],[-1,0,1]], dtype=float),
                    np.array([[-1,-1,-1],[0,0,0],[1,1,1]], dtype=float)),
        'roberts': (np.array([[1,0],[0,-1]], dtype=float),
                    np.array([[0,1],[-1,0]], dtype=float)),
    }
    Kx, Ky = kernels[method]
    Gx = correlate2d_same(I, Kx)
    Gy = correlate2d_same(I, Ky)
    G = np.sqrt(Gx**2 + Gy**2)

    if thresh is None:
        t = G.mean() + 0.4 * G.std()
        t = max(t, G.max() * 0.05)
        t = min(t, G.max() * 0.90)
        thresh = t

    BW = G > thresh
    return BW, thresh

# =============================================================================
# TESTS
# =============================================================================

print("\n" + "="*60)
print("TEST SUITE: histeq")
print("="*60)

# T1 — output size unchanged
I1 = np.full((4, 6), 50.0); I1[2,3] = 200
J1 = histeq(I1)
check(J1.shape == (4,6), "output size matches input")

# T2 — uniform image unchanged
I2 = np.full((5,5), 128.0)
J2 = histeq(I2)
check(np.all(J2 == J2.flat[0]), "uniform image → all output values equal")

# T3 — dark image spreads to full range
I3 = np.round(np.linspace(0, 50, 100)).reshape(10,10)
J3 = histeq(I3)
check(J3.max() >= 200, f"dark image max expanded to {J3.max():.0f} (>=200)")
check(J3.min() == 0,   f"dark image min is {J3.min():.0f} (==0)")

# T4 — binary image keeps two distinct levels
I4 = np.zeros((6,6)); I4[:3,:] = 255
J4 = histeq(I4)
unique = np.unique(J4)
check(len(unique) == 2, f"binary image still has 2 levels: {unique}")

# T5 — double [0,1] input stays in valid range after rescaling
I5 = np.random.rand(8,8)
I5_scaled = np.round(I5 * 255)  # simulate what histeq does internally
J5 = histeq(I5_scaled)
check(J5.min() >= 0 and J5.max() <= 255, "output in [0,255]")

# T6 — custom n=64
I6 = np.random.randint(0, 256, (10,10), dtype=np.uint8).astype(float)
J6 = histeq(I6, n=64)
check(J6.min() >= 0 and J6.max() <= 255, "n=64: output range valid")

# =============================================================================
print("\n" + "="*60)
print("TEST SUITE: medfilt2")
print("="*60)

# T1 — uniform image: interior pixels unchanged (zero-padding affects only corners)
I1 = np.full((6,6), 100.0)
J1 = medfilt2(I1)
check(np.allclose(J1[1:-1, 1:-1], 100.0), "uniform image interior unchanged (zero-pad ok)")

# T2 — salt-and-pepper removed
I2 = np.full((7,7), 128.0); I2[3,3] = 0; I2[5,5] = 255
J2 = medfilt2(I2)
check(J2[3,3] == 128, f"pepper spike removed (got {J2[3,3]})")
check(J2[5,5] == 128, f"salt spike removed (got {J2[5,5]})")

# T3 — 5x5 suppresses interior spikes (check specific spike pixels, not border count)
I3 = np.full((9,9), 128.0)
I3[4,4] = 10   # interior spike — both 3x3 and 5x5 should remove it
J3_3 = medfilt2(I3, (3,3))
J3_5 = medfilt2(I3, (5,5))
check(J3_3[4,4] == 128, f"3x3 removes interior spike (got {J3_3[4,4]})")
check(J3_5[4,4] == 128, f"5x5 removes interior spike (got {J3_5[4,4]})")

# T4 — symmetric padding keeps uniform image intact
I4 = np.full((5,5), 100.0)
J4s = medfilt2(I4, (3,3), padopt='symmetric')
J4z = medfilt2(I4, (3,3), padopt='zeros')
check(np.allclose(J4s, 100), "symmetric pad: uniform image unchanged")
check(J4z.min() < 100,       "zero pad: border values pulled below 100")

# T5 — 1x3 window: horizontal smoothing only
I5 = np.array([[10,200,10],[10,200,10],[10,200,10]], dtype=float)
J5 = medfilt2(I5, (1,3), padopt='symmetric')
check(J5[1,1] == 10, f"1x3 window centre median = {J5[1,1]} (expected 10)")

# =============================================================================
print("\n" + "="*60)
print("TEST SUITE: edge")
print("="*60)

# T1 — uniform image → no edges
I1 = np.full((8,8), 0.5)
BW1, _ = edge(I1)
check(BW1.sum() == 0, "uniform image → 0 edges (Sobel)")
BW1p, _ = edge(I1, 'prewitt')
check(BW1p.sum() == 0, "uniform image → 0 edges (Prewitt)")
BW1r, _ = edge(I1, 'roberts')
check(BW1r.sum() == 0, "uniform image → 0 edges (Roberts)")

# T2 — horizontal step edge
I2 = np.zeros((9,9)); I2[5:,:] = 1.0
BW2, _ = edge(I2, 'sobel')
row_counts = BW2.sum(axis=1)
edge_row = np.argmax(row_counts)
check(row_counts.max() >= 7, f"horizontal edge: {int(row_counts.max())} pixels on transition row")
check(3 <= edge_row <= 5,    f"edge row index = {edge_row} (expected 3-5)")

# T3 — vertical step edge
I3 = np.zeros((9,9)); I3[:, 5:] = 1.0
BW3, _ = edge(I3, 'sobel')
col_counts = BW3.sum(axis=0)
edge_col = np.argmax(col_counts)
check(col_counts.max() >= 7, f"vertical edge: {int(col_counts.max())} pixels on transition col")
check(3 <= edge_col <= 5,    f"edge col index = {edge_col} (expected 3-5)")

# T4 — manual high threshold → fewer edges
I4 = np.zeros((11,11)); I4[6:,:] = 1.0
BW4_auto, _ = edge(I4, 'sobel')
BW4_high, t = edge(I4, 'sobel', thresh=0.9)
check(BW4_auto.sum() >= BW4_high.sum(),
      f"auto ({BW4_auto.sum()}) >= high-thresh ({BW4_high.sum()}) edges")
check(t == 0.9, "returned thresh == supplied 0.9")

# T5 — Sobel and Prewitt agree on edge row
I5 = np.zeros((9,9)); I5[5:,:] = 1.0
BW5s, _ = edge(I5, 'sobel')
BW5p, _ = edge(I5, 'prewitt')
rs = np.where(BW5s.sum(axis=1) > 0)[0]
rp = np.where(BW5p.sum(axis=1) > 0)[0]
check(len(rs) > 0 and len(rp) > 0, "both methods detect at least one edge row")
check(rs[0] == rp[0], f"Sobel and Prewitt agree on first edge row (row {rs[0]})")

# T6 — uint8 input
I6 = np.zeros((7,7), dtype=np.uint8); I6[4:,:] = 200
BW6, _ = edge(I6.astype(float), 'sobel')
check(BW6.shape == (7,7), "output size matches uint8-like input")
check(BW6.sum() > 0, f"edges detected from uint8-like input ({BW6.sum()} pixels)")

# =============================================================================
print("\n" + "="*60)
print(f"TOTAL: {passed} passed  |  {failed} failed")
print("="*60 + "\n")
