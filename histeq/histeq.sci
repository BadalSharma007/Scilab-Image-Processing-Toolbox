// =============================================================================
// histeq.sci — Histogram Equalization
// Scilab implementation equivalent to Octave's histeq() in the 'image' package
// Author : Badal Kumar Sharma
// =============================================================================

function J = histeq(I, n)
// HISTEQ — Enhance image contrast using histogram equalization.
//
// Calling Sequence:
//   J = histeq(I)
//   J = histeq(I, n)
//
// Parameters:
//   I : Input grayscale image.
//         Accepted types: uint8 (values 0–255), uint16 (values 0–65535),
//         or double. If double values are in [0, 1] they are treated as
//         normalised; otherwise they are assumed to be in [0, 255].
//   n : (Optional) Number of gray levels used to build the equalisation
//         lookup table. Must satisfy 2 ≤ n ≤ L where L is the dynamic
//         range implied by the input type (256 for uint8, 65536 for
//         uint16). Default: L.
//   J : Output contrast-enhanced image. Same size and type as I.
//
// Description:
//   Histogram equalisation is a global contrast-enhancement technique that
//   redistributes pixel intensities so that the cumulative histogram of
//   the output is approximately flat (uniform distribution).
//
//   Algorithm:
//     1. Compute the normalised histogram H[k] for k = 0 … L-1.
//     2. Compute the cumulative distribution: CDF[k] = Σ_{i=0}^{k} H[i].
//     3. Build a look-up table using the standard transformation:
//            T(k) = round( (CDF[k] − CDF_min) / (N − CDF_min) × (L−1) )
//        where N = total pixel count and CDF_min is the smallest non-zero
//        CDF entry.
//     4. Map every input pixel through T to produce the output image.
//
// Examples:
//   // Minimal usage
//   I = uint8(linspace(0, 100, 25));
//   I = matrix(I, 5, 5);
//   J = histeq(I);
//
// See also: imhist, imadjust
// =============================================================================

    if argn(2) < 1 then
        error("histeq: at least one input argument required.");
    end

    // -------------------------------------------------------------------------
    // 1. Detect input type and convert to floating-point working array I_d
    // -------------------------------------------------------------------------
    input_type = typeof(I);

    if input_type == "uint8" then
        L   = 256;
        I_d = double(I);                        // values in [0, 255]

    elseif input_type == "uint16" then
        L   = 65536;
        I_d = double(I);                        // values in [0, 65535]

    else
        I_d = double(I);
        if max(I_d(:)) <= 1.0 & min(I_d(:)) >= 0.0 then
            // Normalised double image — scale to integer range [0, 255]
            I_d        = I_d * 255;
            input_type = "double_unit";         // remember for output conversion
        else
            input_type = "double_raw";
        end
        L = 256;
    end

    // -------------------------------------------------------------------------
    // 2. Validate / default n
    // -------------------------------------------------------------------------
    if argn(2) < 2 | isempty(n) then
        n = L;
    end

    if n < 2 | n > L then
        error("histeq: n must satisfy 2 <= n <= " + string(L));
    end

    // -------------------------------------------------------------------------
    // 3. Clamp and round pixel values to integer range [0, L-1]
    // -------------------------------------------------------------------------
    I_d = round(I_d);
    I_d = max(0, min(L - 1, I_d));

    [rows, cols] = size(I_d);
    N = rows * cols;                            // total number of pixels

    // -------------------------------------------------------------------------
    // 4. Compute histogram  hist_cnt(k+1) = number of pixels with value k
    // -------------------------------------------------------------------------
    hist_cnt = zeros(1, L);
    I_flat   = I_d(:);                         // column vector, N × 1

    for k = 0 : L-1
        hist_cnt(k + 1) = sum(I_flat == k);
    end

    // -------------------------------------------------------------------------
    // 5. Compute cumulative distribution function (CDF)
    // -------------------------------------------------------------------------
    cdf = cumsum(hist_cnt);

    // Find first non-zero CDF entry
    nz = find(cdf > 0);
    if isempty(nz) then
        J = I;
        return;
    end
    cdf_min = cdf(nz(1));

    denom = N - cdf_min;
    if denom == 0 then
        // All pixels have identical value — nothing to equalise
        J = I;
        return;
    end

    // -------------------------------------------------------------------------
    // 6. Build look-up table (LUT) via the equalisation formula
    // -------------------------------------------------------------------------
    lut = round((cdf - cdf_min) / denom * (L - 1));
    lut = max(0, min(L - 1, lut));             // clamp to valid range

    // -------------------------------------------------------------------------
    // 7. Apply LUT — fully vectorised
    // -------------------------------------------------------------------------
    idx    = I_d(:) + 1;                       // convert to 1-based indices
    J_flat = lut(idx);                         // lookup (vectorised)
    J_d    = matrix(J_flat, rows, cols);       // reshape to image dimensions

    // -------------------------------------------------------------------------
    // 8. Convert output to the original data type
    // -------------------------------------------------------------------------
    if input_type == "uint8" then
        J = uint8(J_d);
    elseif input_type == "uint16" then
        J = uint16(J_d);
    elseif input_type == "double_unit" then
        J = J_d / 255;                         // back to [0, 1]
    else
        J = J_d;                               // keep as double in [0, 255]
    end

endfunction
