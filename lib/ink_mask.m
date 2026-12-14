function [ink, mask] = ink_mask(G)
%INK_MASK Separate pen ink from paper in a grayscale image (double, [0,1]).
%   ink  - ink strength in [0,1] (1 = darkest ink)
%   mask - logical mask of ink pixels, with ruled/grid lines and
%          border-touching remnants removed. Empty mask if no ink is found.
ink = 1 - G;
ink = ink - median(ink(:));            % subtract the paper level
ink(ink < 0) = 0;
mask = false(size(G));
if max(ink(:)) < 0.15, return; end     % blank
ink = ink / max(ink(:));

% Otsu threshold, but never below 0.5 so faint grey grid lines are not ink
mask = ink > max(otsu_threshold(ink), 0.5);

% remove (almost) complete rows/columns: straight grid lines
mask(mean(mask, 2) > 0.6, :) = false;
mask(:, mean(mask, 1) > 0.6) = false;

% remove remnants connected to each border band, unless they are the digit
% itself (morphological reconstruction implemented with conv2)
bw = max(2, round(0.04 * min(size(mask))));
for side = 1:4
    band = false(size(mask));
    switch side
        case 1, band(1:bw, :) = true;
        case 2, band(end-bw+1:end, :) = true;
        case 3, band(:, 1:bw) = true;
        case 4, band(:, end-bw+1:end) = true;
    end
    seed = mask & band;
    while true
        grown = (conv2(double(seed), ones(3), 'same') > 0) & mask;
        if isequal(grown, seed), break; end
        seed = grown;
    end
    if nnz(seed) < 0.3 * nnz(mask), mask = mask & ~seed; end
end
end
