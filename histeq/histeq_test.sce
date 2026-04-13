// =============================================================================
// histeq_test.sce — Test script for histeq()
// Run this file directly in Scilab: exec('histeq_test.sce')
// =============================================================================

exec('histeq.sci', -1);   // load the function (suppress output)

passed = 0;
failed = 0;

function assert_close(a, b, tol, msg)
    if max(abs(double(a(:)) - double(b(:)))) <= tol then
        mprintf("  [PASS] %s\n", msg);
        passed = passed + 1;
    else
        mprintf("  [FAIL] %s  (max_diff = %g)\n", msg, max(abs(double(a(:)) - double(b(:)))));
        failed = failed + 1;
    end
endfunction

function assert_true(cond, msg)
    if cond then
        mprintf("  [PASS] %s\n", msg);
        passed = passed + 1;
    else
        mprintf("  [FAIL] %s\n", msg);
        failed = failed + 1;
    end
endfunction

mprintf("\n=== Test Suite: histeq ===\n\n");

// -----------------------------------------------------------------------------
// Test 1 — Output size and type preserved for uint8 input
// -----------------------------------------------------------------------------
mprintf("Test 1: Output size and type match uint8 input\n");
I1 = uint8(50 * ones(4, 6));
I1(2,3) = uint8(200);
J1 = histeq(I1);
assert_true(typeof(J1) == "uint8",  "output type is uint8");
assert_true(size(J1,1) == 4 & size(J1,2) == 6, "output size matches input");

// -----------------------------------------------------------------------------
// Test 2 — Fully uniform image: output must equal input (no information to equalise)
// -----------------------------------------------------------------------------
mprintf("\nTest 2: Uniform image — output equals input\n");
I2 = uint8(128 * ones(5, 5));
J2 = histeq(I2);
assert_true(max(abs(double(J2(:)) - 128)) == 0, "all pixels remain 128");

// -----------------------------------------------------------------------------
// Test 3 — Dark image (values 0–50): output should spread to nearly full range
// -----------------------------------------------------------------------------
mprintf("\nTest 3: Dark image — spread to full dynamic range\n");
I3 = uint8(round(linspace(0, 50, 100)));
I3 = matrix(I3, 10, 10);
J3 = histeq(I3);
assert_true(max(double(J3(:))) >= 200, "max output >= 200 (range expanded)");
assert_true(min(double(J3(:))) == 0,   "min output is 0");

// -----------------------------------------------------------------------------
// Test 4 — High-contrast input (0s and 255s): structure preserved
// -----------------------------------------------------------------------------
mprintf("\nTest 4: Binary image — two-level output structure preserved\n");
I4 = uint8(zeros(6, 6));
I4(1:3, :) = uint8(255);          // top half white, bottom half black
J4 = histeq(I4);
// After equalisation the two unique values should still be distinct
unique_vals = unique(double(J4(:)));
assert_true(length(unique_vals) == 2, "still exactly two distinct gray levels");
assert_true(unique_vals(1) < unique_vals(2), "lower value < higher value");

// -----------------------------------------------------------------------------
// Test 5 — Double input in [0, 1]: output should remain in [0, 1]
// -----------------------------------------------------------------------------
mprintf("\nTest 5: Double image in [0,1] — output stays in [0,1]\n");
rand("seed", 42);
I5 = rand(8, 8);                   // uniform random in [0, 1]
J5 = histeq(I5);
assert_true(min(J5(:)) >= 0,   "min output >= 0");
assert_true(max(J5(:)) <= 1.0, "max output <= 1");

// -----------------------------------------------------------------------------
// Test 6 — n parameter: fewer bins should still produce valid output
// -----------------------------------------------------------------------------
mprintf("\nTest 6: Custom n=64 bins — output still valid uint8\n");
I6 = uint8(round(rand(10,10) * 255));
J6 = histeq(I6, 64);
assert_true(typeof(J6) == "uint8",         "output is uint8");
assert_true(min(double(J6(:))) >= 0,       "min >= 0");
assert_true(max(double(J6(:))) <= 255,     "max <= 255");

// -----------------------------------------------------------------------------
// Summary
// -----------------------------------------------------------------------------
mprintf("\n--- Results: %d passed, %d failed ---\n\n", passed, failed);
