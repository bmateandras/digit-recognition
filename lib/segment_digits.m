function digits = segment_digits(G, darkBackground)
%SEGMENT_DIGITS Find handwritten digits in a grayscale image and return them
%   left to right as a cell array of 28x28 uint8 images.
%   Digits are separated at gaps in the column-wise ink projection, so they
%   must not touch each other.
digits = {};
[ink, mask] = ink_mask(G);
total = nnz(mask);
if total < 15, return; end
hasInk = any(mask, 1);
d = diff([0 hasInk 0]);
s = find(d == 1); e = find(d == -1) - 1;
gap = max(3, round(0.015 * size(mask, 2)));      % merge tiny gaps inside one digit
k = 1;
while k < numel(s)
    if s(k+1) - e(k) - 1 < gap
        e(k) = e(k+1); s(k+1) = []; e(k+1) = [];
    else
        k = k + 1;
    end
end
for k = 1:numel(s)
    M = mask(:, s(k):e(k));
    if nnz(M) < 0.05 * total, continue; end      % speck, not a digit
    img = crop_to_28(ink(:, s(k):e(k)), M, darkBackground);
    if ~isempty(img), digits{end+1} = img; end %#ok<AGROW>
end
end
