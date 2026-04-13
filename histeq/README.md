# `histeq` — Histogram Equalization

## Description

`histeq` enhances the contrast of a grayscale image by applying **histogram
equalization**: a technique that redistributes pixel intensities so that the
cumulative histogram of the output image is approximately uniform (flat).

Dark images become brighter, low-contrast images become more vivid, and the
full dynamic range of the display is exploited.

This function mirrors the behaviour of Octave's `histeq()` from the `image`
package.

---

## Calling Sequence

```scilab
J = histeq(I)
J = histeq(I, n)
```

---

## Parameters

| Parameter | Type | Description |
|-----------|------|-------------|
| `I` | uint8 / uint16 / double | Input **grayscale** image. For `uint8` inputs pixel values must be in **[0, 255]**; for `uint16` in **[0, 65535]**; for `double` either in **[0, 1]** (normalised) or **[0, 255]**. |
| `n` | integer (optional) | Number of histogram bins used to build the equalisation look-up table. Must satisfy `2 ≤ n ≤ L` where `L = 256` for uint8 and `L = 65536` for uint16. **Default:** `L`. |
| `J` | same type as `I` | Output contrast-enhanced image. Same size and data type as `I`. |

---

## Algorithm

1. **Histogram** — Count the frequency of every integer intensity level
   `k ∈ {0, …, L−1}`.
2. **CDF** — Compute the cumulative distribution function
   `CDF[k] = Σ_{i=0}^{k} hist[i]`.
3. **Look-up table** — Apply the standard equalisation formula:

   ```
   T(k) = round( (CDF[k] − CDF_min) / (N − CDF_min) × (L − 1) )
   ```

   where `N` is the total pixel count and `CDF_min` is the smallest non-zero
   CDF value.
4. **Mapping** — Replace every input pixel with its transformed value via the
   look-up table (fully vectorised, no pixel loops).

---

## Files

| File | Purpose |
|------|---------|
| `histeq.sci` | Function definition — load with `exec('histeq.sci')` |
| `histeq_test.sce` | Self-contained test suite (6 test cases) |
| `README.md` | This documentation |

---

## Test Cases

Run `exec('histeq_test.sce')` from Scilab's working directory.

| # | Description | Expected Behaviour |
|---|-------------|-------------------|
| 1 | `uint8` input | Output type = `uint8`, size unchanged |
| 2 | Uniform image (all pixels = 128) | Output identical to input (nothing to equalise) |
| 3 | Dark image (values 0–50) | Max output ≥ 200; full range utilised |
| 4 | Binary image (0 and 255) | Two-level structure preserved, values distinct |
| 5 | `double` image in `[0, 1]` | Output stays within `[0, 1]` |
| 6 | Custom `n = 64` | Output type and range remain valid |

---

## Usage Example

```scilab
exec('histeq.sci');

// Create a synthetic low-contrast image
I = uint8(round(rand(128, 128) * 80 + 87));   // values 87–167

// Apply histogram equalisation
J = histeq(I);

// Display
clf();
subplot(1, 2, 1); Matplot(double(I));  xtitle("Original");
subplot(1, 2, 2); Matplot(double(J));  xtitle("Equalised");
```

---

## Notes

- **Uniform images** (all pixels identical) are returned unchanged because
  their histogram has a single non-zero bin and equalisation is undefined.
- The `n` parameter can reduce the number of distinct output levels; this is
  useful when quantisation artefacts from full-range equalisation are
  undesirable.
- For colour images, convert to YCbCr (or HSV), equalise only the luminance
  channel, then convert back to avoid hue distortion.

---

## Reference

- R. C. Gonzalez & R. E. Woods, *Digital Image Processing*, 4th ed.,
  Pearson, 2018. Chapter 3.3 — Histogram Processing.
- Octave `image` package source:
  `https://sourceforge.net/p/octave/image/ci/default/tree/inst/histeq.m`
