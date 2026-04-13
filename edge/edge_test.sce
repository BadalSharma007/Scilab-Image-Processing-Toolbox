// =============================================================================
// edge_test.sce — Test script for edge()
// Run this file directly in Scilab: exec('edge_test.sce')
// =============================================================================

exec('edge.sci', -1);

passed = 0;
failed = 0;

function assert_true(cond, msg)
    if cond then
        mprintf("  [PASS] %s\n", msg);
        passed = passed + 1;
    else
        mprintf("  [FAIL] %s\n", msg);
        failed = failed + 1;
    end
endfunction

mprintf("\n=== Test Suite: edge ===\n\n");

// -----------------------------------------------------------------------------
// Test 1 — Uniform image: no edges should be detected
// -----------------------------------------------------------------------------
mprintf("Test 1: Uniform image produces no edges\n");
I1 = ones(8, 8) * 0.5;
BW1 = edge(I1);
assert_true(sum(BW1(:)) == 0, "zero edges detected in uniform image (Sobel)");

BW1p = edge(I1, 'prewitt');
assert_true(sum(BW1p(:)) == 0, "zero edges detected (Prewitt)");

BW1r = edge(I1, 'roberts');
assert_true(sum(BW1r(:)) == 0, "zero edges detected (Roberts)");

// -----------------------------------------------------------------------------
// Test 2 — Horizontal step edge: detects a row of edges
// -----------------------------------------------------------------------------
mprintf("\nTest 2: Horizontal step edge — edge row detected\n");
I2 = zeros(9, 9);
I2(5:9, :) = 1;                      // step at row 4→5
BW2 = edge(I2, 'sobel');
// The transition row should contain the most edge pixels
edge_counts_per_row = sum(double(BW2), 'c');   // sum across columns
[max_count, edge_row] = max(edge_counts_per_row);
assert_true(max_count >= 7,     "at least 7 edge pixels on the transition row");
assert_true(edge_row >= 4 & edge_row <= 5, "edge row is near row 4 or 5");

// -----------------------------------------------------------------------------
// Test 3 — Vertical step edge: detects a column of edges
// -----------------------------------------------------------------------------
mprintf("\nTest 3: Vertical step edge — edge column detected\n");
I3 = zeros(9, 9);
I3(:, 5:9) = 1;                      // step at col 4→5
BW3 = edge(I3, 'sobel');
edge_counts_per_col = sum(double(BW3), 'r');   // sum across rows
[max_count, edge_col] = max(edge_counts_per_col);
assert_true(max_count >= 7,     "at least 7 edge pixels on the transition column");
assert_true(edge_col >= 4 & edge_col <= 5, "edge column is near col 4 or 5");

// -----------------------------------------------------------------------------
// Test 4 — Manual threshold: user-supplied threshold respected
// -----------------------------------------------------------------------------
mprintf("\nTest 4: Manual threshold — stricter threshold gives fewer edges\n");
I4 = zeros(11, 11);
I4(6:11, :) = 1;
[BW4_auto, t_auto] = edge(I4, 'sobel');
[BW4_high, t_high] = edge(I4, 'sobel', 0.9);   // very high threshold

assert_true(sum(double(BW4_auto(:))) >= sum(double(BW4_high(:))), ...
            "auto threshold gives >= edges vs very high manual threshold");
assert_true(t_high == 0.9, "returned thresh matches the supplied value");

// -----------------------------------------------------------------------------
// Test 5 — Method comparison: Sobel and Prewitt give similar results for a
//          clean step edge; Roberts (2×2) gives a shifted edge
// -----------------------------------------------------------------------------
mprintf("\nTest 5: Sobel vs Prewitt locate edge in the same row\n");
I5 = zeros(9, 9);
I5(5:9, :) = 1;

BW5s = edge(I5, 'sobel');
BW5p = edge(I5, 'prewitt');

// Both methods should find an edge somewhere between rows 3 and 6
row_any_s = find(sum(double(BW5s), 'c') > 0);
row_any_p = find(sum(double(BW5p), 'c') > 0);
assert_true(~isempty(row_any_s), "Sobel detects at least one edge row");
assert_true(~isempty(row_any_p), "Prewitt detects at least one edge row");
assert_true(row_any_s(1) == row_any_p(1), "Sobel and Prewitt agree on edge row");

// -----------------------------------------------------------------------------
// Test 6 — uint8 input: function accepts uint8 without errors
// -----------------------------------------------------------------------------
mprintf("\nTest 6: uint8 input accepted and produces valid boolean output\n");
I6 = uint8(zeros(7, 7));
I6(4:7, :) = uint8(200);
BW6 = edge(I6, 'sobel');
assert_true(size(BW6, 1) == 7 & size(BW6, 2) == 7, "output size matches uint8 input");
assert_true(sum(double(BW6(:))) > 0, "at least one edge pixel detected from uint8 input");

// -----------------------------------------------------------------------------
// Summary
// -----------------------------------------------------------------------------
mprintf("\n--- Results: %d passed, %d failed ---\n\n", passed, failed);
