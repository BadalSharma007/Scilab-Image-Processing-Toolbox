# Scilab Image Processing Toolbox

**IIT Bombay Screening Task** — Implementation of three image processing functions
in Scilab, mirroring Octave's `image` package.

**Author:** Badal Kumar Sharma

---

## Demo

![Summary](demo_images/summary_card.png)

---

## Functions Implemented

| Function | Category | Octave Equivalent |
|----------|----------|------------------|
| [`histeq`](#1-histeq) | Contrast Enhancement | `histeq()` |
| [`medfilt2`](#2-medfilt2) | Noise Reduction | `medfilt2()` |
| [`edge`](#3-edge) | Feature Detection | `edge()` |

---

## 1. `histeq`

Enhances image contrast by redistributing pixel intensities so the cumulative
histogram is approximately flat (uniform distribution).

**Formula:** `T(k) = round((CDF[k] − CDF_min) / (N − CDF_min) × (L−1))`

![histeq demo](demo_images/histeq_demo.png)

```scilab
exec('histeq/histeq.sci');
J = histeq(I);        // default: 256 bins
J = histeq(I, 64);    // custom bin count
```

Supports `uint8`, `uint16`, and `double` inputs.

---

## 2. `medfilt2`

Removes salt-and-pepper noise by replacing each pixel with the median of its
neighbourhood. Preserves edges — unlike linear (mean) filters.

![medfilt2 demo](demo_images/medfilt2_demo.png)

```scilab
exec('medfilt2/medfilt2.sci');
J = medfilt2(I);                        // 3×3 window, zero padding
J = medfilt2(I, [5 5]);                 // 5×5 window
J = medfilt2(I, [3 3], 'symmetric');    // mirror padding at borders
```

---

## 3. `edge`

Detects edges by computing the gradient magnitude using classical first-order
operators and thresholding the result.

Supported methods: **Sobel** (default), **Prewitt**, **Roberts**.

![edge demo](demo_images/edge_demo.png)

```scilab
exec('edge/edge.sci');
BW = edge(I);                    // Sobel, auto threshold
BW = edge(I, 'prewitt');
BW = edge(I, 'roberts');
[BW, t] = edge(I, 'sobel', 0.15); // manual threshold
```

---

## Test Results

All 28 test cases pass.

```
============================================================
TEST SUITE: histeq
============================================================
  [PASS] output size matches input
  [PASS] uniform image → all output values equal
  [PASS] dark image max expanded to 255 (>=200)
  [PASS] dark image min is 0 (==0)
  [PASS] binary image still has 2 levels: [  0 255]
  [PASS] output in [0,255]
  [PASS] n=64: output range valid

============================================================
TEST SUITE: medfilt2
============================================================
  [PASS] uniform image interior unchanged (zero-pad ok)
  [PASS] pepper spike removed (got 128.0)
  [PASS] salt spike removed (got 128.0)
  [PASS] 3x3 removes interior spike (got 128.0)
  [PASS] 5x5 removes interior spike (got 128.0)
  [PASS] symmetric pad: uniform image unchanged
  [PASS] zero pad: border values pulled below 100
  [PASS] 1x3 window centre median = 10.0 (expected 10)

============================================================
TEST SUITE: edge
============================================================
  [PASS] uniform image → 0 edges (Sobel)
  [PASS] uniform image → 0 edges (Prewitt)
  [PASS] uniform image → 0 edges (Roberts)
  [PASS] horizontal edge: 9 pixels on transition row
  [PASS] edge row index = 4 (expected 3-5)
  [PASS] vertical edge: 9 pixels on transition col
  [PASS] edge col index = 4 (expected 3-5)
  [PASS] auto (22) >= high-thresh (22) edges
  [PASS] returned thresh == supplied 0.9
  [PASS] both methods detect at least one edge row
  [PASS] Sobel and Prewitt agree on first edge row (row 4)
  [PASS] output size matches uint8-like input
  [PASS] edges detected from uint8-like input (14 pixels)

============================================================
TOTAL: 28 passed  |  0 failed
============================================================
```

---

## Repository Structure

```
├── histeq/
│   ├── histeq.sci          # Scilab function
│   ├── histeq_test.sce     # Test cases (run in Scilab)
│   └── README.md
├── medfilt2/
│   ├── medfilt2.sci
│   ├── medfilt2_test.sce
│   └── README.md
├── edge/
│   ├── edge.sci
│   ├── edge_test.sce
│   └── README.md
├── demo_images/            # Visual output (auto-generated)
├── verify_all.py           # Algorithm validation in Python
└── generate_demo.py        # Script that produced demo_images/
```

## Running in Scilab

```scilab
// From Scilab console:
cd('/path/to/histeq');   exec('histeq_test.sce')
cd('../medfilt2');        exec('medfilt2_test.sce')
cd('../edge');            exec('edge_test.sce')
```

## References

- R. C. Gonzalez & R. E. Woods, *Digital Image Processing*, 4th ed., Pearson, 2018.
- Octave `image` package: https://octave.sourceforge.io/image/
