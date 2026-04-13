// =============================================================================
// medfilt2.sci — Two-Dimensional Median Filtering
// Scilab implementation equivalent to Octave's medfilt2() in the 'image' package
// Author : Badal Kumar Sharma
// =============================================================================

function J = medfilt2(I, varargin)
// MEDFILT2 — Apply a 2-D median filter to a grayscale image.
//
// Calling Sequence:
//   J = medfilt2(I)
//   J = medfilt2(I, [m n])
//   J = medfilt2(I, [m n], padopt)
//
// Parameters:
//   I       : Input grayscale image (uint8, uint16, or double).
//   [m n]   : (Optional) Size of the rectangular sliding window in rows (m)
//             and columns (n). Both must be positive integers.
//             Default: [3 3].
//   padopt  : (Optional) Border-padding strategy (string):
//               'zeros'     — pad with 0 (default, matches Octave default)
//               'symmetric' — mirror-reflect the image at each border
//   J       : Output filtered image. Same size and type as I.
//
// Description:
//   For every pixel (i, j) the output value is the median of all pixels
//   inside an m×n neighbourhood centred on (i, j).  The border pixels are
//   handled according to the chosen padding option.
//
//   Median filtering is a nonlinear spatial operation that:
//     • Removes salt-and-pepper (impulse) noise very effectively.
//     • Preserves edges better than linear averaging filters.
//     • Does not introduce new intensity values (order-statistic filter).
//
// Examples:
//   // Remove salt-and-pepper noise from a uint8 image
//   I = uint8(128 * ones(7,7));
//   I(3,3) = uint8(0);    // pepper spike
//   I(5,5) = uint8(255);  // salt spike
//   J = medfilt2(I);      // both spikes removed
//
// See also: filter2, imfilter, wiener2
// =============================================================================

    if argn(2) < 1 then
        error("medfilt2: at least one input argument required.");
    end

    // -------------------------------------------------------------------------
    // 1. Parse optional arguments
    // -------------------------------------------------------------------------
    domain = [3, 3];
    padopt = 'zeros';

    if argn(2) >= 2 then
        domain = varargin(1);
    end
    if argn(2) >= 3 then
        padopt = varargin(2);
    end

    // Validate neighbourhood size
    if length(domain) ~= 2 then
        error("medfilt2: neighbourhood must be a 2-element vector [m n].");
    end
    m = domain(1);
    n = domain(2);
    if m < 1 | n < 1 then
        error("medfilt2: neighbourhood dimensions must be >= 1.");
    end
    m = round(m);
    n = round(n);

    // Validate padding option
    if padopt ~= 'zeros' & padopt ~= 'symmetric' then
        error("medfilt2: unknown padding option '" + padopt + ...
              "'. Use 'zeros' or 'symmetric'.");
    end

    // -------------------------------------------------------------------------
    // 2. Convert input to double working array
    // -------------------------------------------------------------------------
    input_type = typeof(I);
    I_d = double(I);

    [rows, cols] = size(I_d);

    // Half-widths for symmetric padding
    pr = floor(m / 2);    // pad rows
    pc = floor(n / 2);    // pad cols

    // -------------------------------------------------------------------------
    // 3. Build padded image
    // -------------------------------------------------------------------------
    R = rows + 2 * pr;
    C = cols + 2 * pc;
    I_pad = zeros(R, C);
    I_pad(pr+1 : pr+rows, pc+1 : pc+cols) = I_d;    // centre block

    if padopt == 'symmetric' then
        // Row reflections
        for k = 1 : pr
            I_pad(pr+1-k,    pc+1:pc+cols) = I_d(k,      :);   // top
            I_pad(pr+rows+k, pc+1:pc+cols) = I_d(rows+1-k, :); // bottom
        end
        // Column reflections
        for k = 1 : pc
            I_pad(pr+1:pr+rows, pc+1-k)    = I_d(:, k);        // left
            I_pad(pr+1:pr+rows, pc+cols+k) = I_d(:, cols+1-k); // right
        end
        // Corner reflections (row + col simultaneously)
        for kr = 1 : pr
            for kc = 1 : pc
                I_pad(pr+1-kr,    pc+1-kc)    = I_d(kr,        kc);
                I_pad(pr+rows+kr, pc+1-kc)    = I_d(rows+1-kr, kc);
                I_pad(pr+1-kr,    pc+cols+kc) = I_d(kr,        cols+1-kc);
                I_pad(pr+rows+kr, pc+cols+kc) = I_d(rows+1-kr, cols+1-kc);
            end
        end
    end

    // -------------------------------------------------------------------------
    // 4. Apply median filter — slide the m×n window over every output pixel
    //    Using Scilab's built-in median() for clarity and correctness.
    // -------------------------------------------------------------------------
    J_d = zeros(rows, cols);

    for i = 1 : rows
        for j = 1 : cols
            neighbourhood = I_pad(i : i+m-1, j : j+n-1);
            J_d(i, j)     = median(neighbourhood(:));
        end
    end

    // -------------------------------------------------------------------------
    // 5. Convert output to original data type
    // -------------------------------------------------------------------------
    if input_type == "uint8" then
        J = uint8(J_d);
    elseif input_type == "uint16" then
        J = uint16(J_d);
    else
        J = J_d;
    end

endfunction
