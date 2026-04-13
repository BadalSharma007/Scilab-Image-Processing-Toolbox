// =============================================================================
// edge.sci — Edge Detection
// Scilab implementation equivalent to Octave's edge() in the 'image' package
// Supports: Sobel, Prewitt, Roberts operators
// Author : Badal Kumar Sharma
// =============================================================================

function [BW, thresh] = edge(I, varargin)
// EDGE — Detect edges in a grayscale image.
//
// Calling Sequence:
//   BW = edge(I)
//   BW = edge(I, method)
//   BW = edge(I, method, thresh)
//   [BW, thresh] = edge(I, ...)
//
// Parameters:
//   I       : Input grayscale image (uint8, uint16, or double).
//             If double, values may be in [0, 1] (normalised) or [0, 255].
//   method  : (Optional) String selecting the edge-detection operator:
//               'sobel'   — 3×3 Sobel gradient operator (default).
//               'prewitt' — 3×3 Prewitt gradient operator.
//               'roberts' — 2×2 Roberts cross-gradient operator.
//   thresh  : (Optional) Scalar threshold applied to the gradient magnitude.
//             If omitted, an automatic threshold is computed as:
//               thresh = mean(G) + 0.4 × std(G)
//             clamped to [5 % max(G), 90 % max(G)].
//   BW      : Boolean matrix. %T (1) where an edge is detected, %F (0) elsewhere.
//             Same size as I.
//   thresh  : The threshold value that was actually used.
//
// Description:
//   Each operator approximates the spatial gradient ∂I/∂x and ∂I/∂y by
//   correlating the image with directional kernels Kx and Ky:
//
//       Gx = I ⊛ Kx,   Gy = I ⊛ Ky,   G = sqrt(Gx² + Gy²)
//
//   Pixels with G > thresh are classified as edges.
//
//   Operator kernels:
//     Sobel Kx = [-1  0  1; -2  0  2; -1  0  1]
//     Sobel Ky = [-1 -2 -1;  0  0  0;  1  2  1]
//
//     Prewitt Kx = [-1  0  1; -1  0  1; -1  0  1]
//     Prewitt Ky = [-1 -1 -1;  0  0  0;  1  1  1]
//
//     Roberts Kx = [1  0; 0 -1]
//     Roberts Ky = [0  1; -1  0]
//
// Examples:
//   I = zeros(9, 9);
//   I(5:9, :) = 1;             // step edge at row 5
//   [BW, t] = edge(I, 'sobel');
//
// See also: imfilter, fspecial, gradient
// =============================================================================

    if argn(2) < 1 then
        error("edge: at least one input argument required.");
    end

    // -------------------------------------------------------------------------
    // 1. Parse optional arguments
    // -------------------------------------------------------------------------
    method = 'sobel';
    thresh = [];

    if argn(2) >= 2 then
        method = varargin(1);
    end
    if argn(2) >= 3 then
        thresh = varargin(2);
    end

    // Validate method
    valid_methods = ['sobel', 'prewitt', 'roberts'];
    if ~or(method == valid_methods) then
        error("edge: unknown method '" + method + ...
              "'. Choose 'sobel', 'prewitt', or 'roberts'.");
    end

    // -------------------------------------------------------------------------
    // 2. Normalise input to double in [0, 1]
    // -------------------------------------------------------------------------
    input_type = typeof(I);
    if input_type == "uint8" then
        I_d = double(I) / 255;
    elseif input_type == "uint16" then
        I_d = double(I) / 65535;
    else
        I_d = double(I);
        if max(I_d(:)) > 1 then
            I_d = I_d / 255;
        end
    end

    // -------------------------------------------------------------------------
    // 3. Select gradient kernels
    // -------------------------------------------------------------------------
    select method
    case 'sobel' then
        Kx = [-1,  0,  1
              -2,  0,  2
              -1,  0,  1];
        Ky = [-1, -2, -1
               0,  0,  0
               1,  2,  1];

    case 'prewitt' then
        Kx = [-1,  0,  1
              -1,  0,  1
              -1,  0,  1];
        Ky = [-1, -1, -1
               0,  0,  0
               1,  1,  1];

    case 'roberts' then
        Kx = [ 1,  0
               0, -1];
        Ky = [ 0,  1
              -1,  0];
    end

    // -------------------------------------------------------------------------
    // 4. Compute gradient components via 2D correlation (same-size output)
    // -------------------------------------------------------------------------
    Gx = correlate2d(I_d, Kx);
    Gy = correlate2d(I_d, Ky);

    // -------------------------------------------------------------------------
    // 5. Gradient magnitude
    // -------------------------------------------------------------------------
    G = sqrt(Gx .^ 2 + Gy .^ 2);

    // -------------------------------------------------------------------------
    // 6. Auto-threshold (if not supplied)
    // -------------------------------------------------------------------------
    G_max = max(G(:));

    if isempty(thresh) | thresh == [] then
        thresh = mean(G(:)) + 0.4 * stdev(G(:));
        thresh = max(thresh, G_max * 0.05);
        thresh = min(thresh, G_max * 0.90);
    end

    // -------------------------------------------------------------------------
    // 7. Threshold → binary edge map
    // -------------------------------------------------------------------------
    BW = G > thresh;

endfunction

// =============================================================================
// HELPER: correlate2d
//   Correlates image I with kernel K, producing a same-size output.
//   Borders are handled with zero-padding.
//   (Equivalent to MATLAB/Octave's filter2(K, I) or imfilter with 'corr'.)
// =============================================================================
function G = correlate2d(I, K)
    [ri, ci] = size(I);
    [rk, ck] = size(K);

    pr = floor(rk / 2);   // row half-pad
    pc = floor(ck / 2);   // col half-pad

    // Symmetric-pad the image (avoids fake border edges on uniform regions)
    I_pad = zeros(ri + 2*pr, ci + 2*pc);
    I_pad(pr+1 : pr+ri, pc+1 : pc+ci) = I;
    // Row reflections
    for k = 1 : pr
        I_pad(pr+1-k,   pc+1:pc+ci) = I(k, :);
        I_pad(pr+ri+k,  pc+1:pc+ci) = I(ri+1-k, :);
    end
    // Column reflections
    for k = 1 : pc
        I_pad(pr+1:pr+ri, pc+1-k)   = I(:, k);
        I_pad(pr+1:pr+ri, pc+ci+k)  = I(:, ci+1-k);
    end

    G = zeros(ri, ci);

    for i = 1 : ri
        for j = 1 : ci
            patch   = I_pad(i : i+rk-1, j : j+ck-1);
            G(i, j) = sum(sum(patch .* K));
        end
    end
endfunction
