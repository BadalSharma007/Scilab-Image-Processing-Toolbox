# `edge` — Edge Detection

## Description

`edge` detects edges in a grayscale image by computing the **spatial gradient
magnitude** using classical first-order derivative operators and thresholding
the result to produce a binary edge map.

Three operators are supported:

| Method | Kernel size | Characteristic |
|--------|-------------|---------------|
| `'sobel'` (default) | 3 × 3 | Centre-weighted; good noise suppression |
| `'prewitt'` | 3 × 3 | Uniform weighting; slightly simpler |
| `'roberts'` | 2 × 2 | Diagonal operators; minimal smoothing |

This function mirrors the behaviour of Octave's `edge()` from the `image`
package.

---

## Calling Sequence

```scilab
BW           = edge(I)
BW           = edge(I, method)
BW           = edge(I, method, thresh)
[BW, thresh] = edge(I, ...)
```

---

## Parameters

| Parameter | Type | Description |
|-----------|------|-------------|
| `I` | uint8 / uint16 / double | Input **grayscale** image. Double values may be in `[0,1]` or `[0,255]`. |
| `method` | string (optional) | Edge operator: `'sobel'` (default), `'prewitt'`, or `'roberts'`. |
| `thresh` | scalar (optional) | Threshold applied to the gradient magnitude `G`. Pixels with `G > thresh` are marked as edges. If omitted, an automatic value is computed. |
| `BW` | boolean matrix | Binary edge map (`%T` = edge, `%F` = background). Same size as `I`. |
| `thresh` | scalar | The threshold that was used (auto-computed or user-supplied). |

---

## Algorithm

1. **Normalise** the input to `double` in `[0, 1]`.
2. **Correlate** with horizontal kernel `Kx` and vertical kernel `Ky`:

   ```
   Gx = I ⊛ Kx        (horizontal gradient)
   Gy = I ⊛ Ky        (vertical gradient)
   G  = sqrt(Gx² + Gy²)  (gradient magnitude)
   ```

3. **Threshold**: `BW = G > thresh`.
4. **Auto-threshold** (if not supplied):

   ```
   thresh = mean(G) + 0.4 × std(G)
   thresh = clamp(thresh, 5% × max(G), 90% × max(G))
   ```

### Operator Kernels

```
Sobel   Kx = [-1  0  1]    Ky = [-1 -2 -1]
              [-2  0  2]         [ 0  0  0]
              [-1  0  1]         [ 1  2  1]

Prewitt Kx = [-1  0  1]    Ky = [-1 -1 -1]
              [-1  0  1]         [ 0  0  0]
              [-1  0  1]         [ 1  1  1]

Roberts Kx = [ 1  0]       Ky = [ 0  1]
              [ 0 -1]            [-1  0]
```

The correlation is performed by `correlate2d()` (a private helper function
defined in `edge.sci`) with zero-padding to preserve the image dimensions.

---

## Files

| File | Purpose |
|------|---------|
| `edge.sci` | Function definition (includes `correlate2d` helper) |
| `edge_test.sce` | Self-contained test suite (6 test cases) |
| `README.md` | This documentation |

---

## Test Cases

Run `exec('edge_test.sce')` from Scilab's working directory.

| # | Description | Expected Behaviour |
|---|-------------|-------------------|
| 1 | Uniform image | Zero edges for all three methods |
| 2 | Horizontal step edge | Edge pixels concentrated on the transition row |
| 3 | Vertical step edge | Edge pixels concentrated on the transition column |
| 4 | Manual threshold | High threshold → fewer edges than auto-threshold |
| 5 | Sobel vs Prewitt agreement | Both methods locate the edge on the same row |
| 6 | `uint8` input | Accepted without error; output size matches input |

---

## Usage Example

```scilab
exec('edge.sci');

// Synthetic image: dark top half, bright bottom half
I = zeros(10, 10);
I(6:10, :) = 1;

// Detect edges with Sobel (default)
[BW, t] = edge(I);
mprintf("Auto threshold: %g\n", t);
mprintf("Edge pixels detected: %d\n", sum(double(BW(:))));

// Compare methods
BW_s = edge(I, 'sobel');
BW_p = edge(I, 'prewitt');
BW_r = edge(I, 'roberts');
```

---

## Notes

- The Sobel operator is generally preferred over Prewitt because the extra
  weight on the centre row/column provides slight Gaussian pre-smoothing,
  making it less sensitive to noise.
- Roberts uses only 2×2 kernels, so it responds to diagonal edges and is
  more noise-sensitive but computationally cheap.
- For noisy images, consider smoothing with `medfilt2` or a Gaussian kernel
  *before* calling `edge`.
- The auto-threshold works well for clean images with a clear intensity step.
  For textured or noisy inputs, supply an explicit `thresh`.

---

## Reference

- R. C. Gonzalez & R. E. Woods, *Digital Image Processing*, 4th ed.,
  Pearson, 2018. Chapter 10.2 — Edge Detection.
- J. Canny, "A computational approach to edge detection," *IEEE Trans.
  Pattern Anal. Mach. Intell.*, vol. 8, no. 6, pp. 679–698, 1986.
- Octave `image` package source:
  `https://sourceforge.net/p/octave/image/ci/default/tree/inst/edge.m`
