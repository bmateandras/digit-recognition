function [digits, boxes, nFixed] = read_grid_auto(G, nRows, nCols, darkBackground)
%READ_GRID_AUTO Read a sheet with nRows rows of nCols handwritten digits, no frame needed.
%   G - grayscale page (double), ideally background-flattened.
%   The ink is separated from the paper once for the whole page; the page is cut
%   into nRows bands at the weakest horizontal ink profile near the expected row
%   positions, and every band is cut into digits at gaps in its column profile.
%   If a band does not contain exactly nCols digits, the widest piece is split at
%   its weakest column / the smallest piece is dropped until it does.
%   digits - nRows x nCols cell of 28x28 uint8 images ([] if a cell failed)
%   boxes  - nRows x nCols cell of [row1 row2 col1 col2] in G coordinates
%   nFixed - number of rows that needed such a correction (0 = clean read)
digits = cell(nRows, nCols); boxes = cell(nRows, nCols); nFixed = 0;
[ink, mask] = ink_mask(G);
if nnz(mask) < 100, nFixed = nRows; return; end

% ---- rows ----
rowMass = sum(mask, 2);
prof = movmean(double(rowMass), max(3, round(0.01 * size(mask, 1))));
c = cumsum(rowMass) / sum(rowMass);
top = find(c >= 0.002, 1); bot = find(c >= 0.998, 1);
pitch = (bot - top) / nRows;
cuts = top;
for k = 1:nRows-1
    x = top + k * pitch;
    a = round(max(cuts(end) + 0.4 * pitch, x - 0.35 * pitch));
    b = round(min(bot, x + 0.35 * pitch));
    [~, i] = min(prof(a:b));
    cuts(end+1) = a + i - 1; %#ok<AGROW>
end
cuts(end+1) = bot;
cuts(1) = max(1, cuts(1) - 4); cuts(end) = min(size(mask, 1), cuts(end) + 4);

% ---- digits in each row ----
for r = 1:nRows
    rr = cuts(r):cuts(r+1);
    M = mask(rr, :); T = ink(rr, :);
    total = nnz(M);
    if total == 0, nFixed = nFixed + 1; continue; end
    [s, e] = ink_runs(any(M, 1), max(3, round(0.015 * size(M, 2))));
    keep = arrayfun(@(k) nnz(M(:, s(k):e(k))) >= 0.02 * total, 1:numel(s));
    s = s(keep); e = e(keep);
    if numel(s) ~= nCols, nFixed = nFixed + 1; end
    colProf = sum(M, 1);
    while numel(s) < nCols && ~isempty(s)          % split the widest piece
        [~, i] = max(e - s);
        w = e(i) - s(i);
        lo = s(i) + round(0.3 * w); hi = e(i) - round(0.3 * w);
        if hi <= lo, break; end
        [~, j] = min(colProf(lo:hi));
        cut = lo + j - 1;
        s = [s(1:i) cut+1 s(i+1:end)]; e = [e(1:i-1) cut e(i:end)];
    end
    while numel(s) > nCols                         % drop the smallest piece
        m = arrayfun(@(k) nnz(M(:, s(k):e(k))), 1:numel(s));
        [~, i] = min(m); s(i) = []; e(i) = [];
    end
    for k = 1:numel(s)
        cc = s(k):e(k);
        digits{r, k} = crop_to_28(T(:, cc), M(:, cc), darkBackground);
        boxes{r, k} = [rr(1) rr(end) cc(1) cc(end)];
    end
end
end
