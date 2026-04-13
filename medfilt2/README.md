# `medfilt2` — Two-Dimensional Median Filtering

## Description

`medfilt2` removes noise from a grayscale image by replacing each pixel with
the **median** of its surrounding neighbourhood.  Unlike the mean filter, the
median filter is a *nonlinear* operation that:

- Eliminates **salt-and-pepper (impulse) noise** very effectively.
- **Preserves edges** — step edges remain sharp because a median cannot lie
  between two well-separated clusters of values.
- Introduces **no new intensity values** (it always picks an existing pixel
  value), avoiding the blurring artefacts of linear filtering.

This function mirrors the behaviour of Octave's `medfilt2()` from the `image`
package.

---

## Calling Sequence

```scilab
J = medfilt2(I)
J = medfilt2(I, [m n])
J = medfilt2(I, [m n], padopt)
```

---

## Parameters

| Parameter | Type | Description |
|-----------|------|-------------|
| `I` | uint8 / uint16 / double | Input **grayscale** image. |
| `[m n]` | 1×2 integer vector (optional) | Size of the sliding window: `m` rows × `n` columns. Both must be positive integers. **Default: `[3 3]`**. |
| `padopt` | string (optional) | Border-padding method. `'zeros'` pads with 0 (default, matches Octave). `'symmetric'` mirror-reflects the image at each border. |
| `J` | same type as `I` | Output filtered image. Same size and data type as `I`. |

---

## Algorithm

1. **Pad** the input image by `⌊m/2⌋` rows and `⌊n/2⌋` columns on each side,
   using the selected padding strategy.
2. **Slide** an `m × n` window across every pixel of the padded image.
3. For each position, **sort** the `m × n` values and select the **median**
   (middle value for odd-sized windows; average of two middle values for
   even-sized windows via Scilab's built-in `median()`).
4. Write the result to the corresponding output pixel.
5. **Restore** the original data type.

---

## Files

| File | Purpose |
|------|---------|
| `medfilt2.sci` | Function definition |
| `medfilt2_test.sce` | Self-contained test suite (6 test cases) |
| `README.md` | This documentation |

---

## Test Cases

Run `exec('medfilt2_test.sce')` from Scilab's working directory.

| # | Description | Expected Behaviour |
|---|-------------|-------------------|
| 1 | Uniform image (all pixels = 100) | Output identical to input |
| 2 | Salt-and-pepper spikes on flat background | Both spikes replaced by background value |
| 3 | Input type propagation | `uint8` → `uint8`; `double` → `double` |
| 4 | 5×5 vs 3×3 window | Larger window removes more noise |
| 5 | `'symmetric'` vs `'zeros'` padding | Symmetric keeps border values; zeros pulls them down |
| 6 | Non-square `[1×3]` window | Smoothes only along the column direction |

---

## Usage Example

```scilab
exec('medfilt2.sci');

// Synthesise a 128-valued image with impulse noise
I = uint8(128 * ones(10, 10));
I(3,4) = uint8(0);    // pepper spike
I(7,8) = uint8(255);  // salt spike

// Apply 3x3 median filter
J = medfilt2(I);

mprintf("Pixel (3,4): before=%d  after=%d\n", double(I(3,4)), double(J(3,4)));
mprintf("Pixel (7,8): before=%d  after=%d\n", double(I(7,8)), double(J(7,8)));
// Both should print 128 after filtering
```

---

## Notes

- For **colour images** apply `medfilt2` independently to each channel.
- Larger windows (e.g., `[5 5]`) give stronger denoising but can blur fine
  detail; `[3 3]` is a good default.
- The `'symmetric'` padding avoids the dark halo that `'zeros'` introduces
  near bright borders.

---

## Reference

- R. C. Gonzalez & R. E. Woods, *Digital Image Processing*, 4th ed.,
  Pearson, 2018. Chapter 5.3 — Order-Statistic (Nonlinear) Spatial Filters.
- Octave `image` package source:
  `https://sourceforge.net/p/octave/image/ci/default/tree/inst/medfilt2.m`
