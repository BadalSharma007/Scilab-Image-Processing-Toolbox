// =============================================================================
// medfilt2_test.sce — Test script for medfilt2()
// Run this file directly in Scilab: exec('medfilt2_test.sce')
// =============================================================================

exec('medfilt2.sci', -1);

passed = 0;
failed = 0;

function assert_equal(a, b, msg)
    if max(abs(double(a(:)) - double(b(:)))) == 0 then
        mprintf("  [PASS] %s\n", msg);
        passed = passed + 1;
    else
        mprintf("  [FAIL] %s  (max diff = %g)\n", msg, max(abs(double(a(:)) - double(b(:)))));
        failed = failed + 1;
    end
endfunction

function assert_close(a, b, tol, msg)
    if max(abs(double(a(:)) - double(b(:)))) <= tol then
        mprintf("  [PASS] %s\n", msg);
        passed = passed + 1;
    else
        mprintf("  [FAIL] %s  (max diff = %g)\n", msg, max(abs(double(a(:)) - double(b(:)))));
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

mprintf("\n=== Test Suite: medfilt2 ===\n\n");

// -----------------------------------------------------------------------------
// Test 1 — Uniform image: filtering a constant image must return the same image
// -----------------------------------------------------------------------------
mprintf("Test 1: Uniform image unchanged by median filter\n");
I1 = uint8(100 * ones(6, 6));
J1 = medfilt2(I1);
assert_equal(I1, J1, "all values remain 100");

// -----------------------------------------------------------------------------
// Test 2 — Salt-and-pepper removal: isolated spikes must be suppressed
// -----------------------------------------------------------------------------
mprintf("\nTest 2: Salt-and-pepper noise removal\n");
I2 = uint8(128 * ones(7, 7));
I2(3, 3) = uint8(0);     // pepper (dark spike)
I2(5, 5) = uint8(255);   // salt   (bright spike)
J2 = medfilt2(I2);
// Interior spikes are surrounded by 128s — median of neighbourhood = 128
assert_true(double(J2(3,3)) == 128, "pepper spike at (3,3) removed → 128");
assert_true(double(J2(5,5)) == 128, "salt spike at (5,5) removed → 128");

// -----------------------------------------------------------------------------
// Test 3 — Output type: uint8 input → uint8 output; double → double
// -----------------------------------------------------------------------------
mprintf("\nTest 3: Output type matches input type\n");
I3a = uint8(round(rand(5,5) * 200));
J3a = medfilt2(I3a);
assert_true(typeof(J3a) == "uint8", "uint8 input → uint8 output");

I3b = rand(5,5) * 200;           // double
J3b = medfilt2(I3b);
assert_true(typeof(J3b) == "constant", "double input → double output");

// -----------------------------------------------------------------------------
// Test 4 — Larger window (5×5): stronger smoothing removes more spikes
// -----------------------------------------------------------------------------
mprintf("\nTest 4: 5×5 window smooths more aggressively than 3×3\n");
I4 = uint8(128 * ones(9, 9));
I4(2,2) = uint8(10);
I4(4,4) = uint8(250);
I4(6,6) = uint8(5);
I4(8,8) = uint8(245);

J4_3 = medfilt2(I4, [3 3]);
J4_5 = medfilt2(I4, [5 5]);

// With 3x3 some border-adjacent spikes may survive; count how many differ from 128
diff3 = sum(double(J4_3(:)) ~= 128);
diff5 = sum(double(J4_5(:)) ~= 128);
assert_true(diff5 <= diff3, "5x5 window removes at least as many spikes as 3x3");

// -----------------------------------------------------------------------------
// Test 5 — Symmetric padding: border values should be non-zero for non-zero image
// -----------------------------------------------------------------------------
mprintf("\nTest 5: Symmetric padding preserves border structure\n");
I5 = double(ones(5,5) * 100);
J5z = medfilt2(I5, [3 3], 'zeros');
J5s = medfilt2(I5, [3 3], 'symmetric');

// With zero-padding the border pixels get pulled towards 0 compared to symmetric
// For a uniform 100-valued image symmetric padding keeps all values at 100
assert_close(J5s, 100 * ones(5,5), 1e-9, "symmetric padding: uniform image unchanged");
// Zero padding pulls border medians below 100
assert_true(min(J5z(:)) < 100, "zero padding reduces border pixel values");

// -----------------------------------------------------------------------------
// Test 6 — Non-square window [1×3]: horizontal line smoothing only
// -----------------------------------------------------------------------------
mprintf("\nTest 6: Horizontal 1x3 window — smoothes along rows only\n");
I6 = double([10 200 10; 10 200 10; 10 200 10]);
J6 = medfilt2(I6, [1 3], 'symmetric');
// For the centre column each 1x3 neighbourhood is [200 10 200] → median = 200
// (with symmetric padding the two neighbours of edge pixels are mirror-reflected)
assert_true(J6(2,2) == 10, "centre-column pixel (2,2) median = 10 with 1x3 window");

// -----------------------------------------------------------------------------
// Summary
// -----------------------------------------------------------------------------
mprintf("\n--- Results: %d passed, %d failed ---\n\n", passed, failed);
