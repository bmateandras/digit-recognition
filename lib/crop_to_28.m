function out = crop_to_28(ink, mask, darkBackground)
%CROP_TO_28 Turn one digit (ink + mask) into a 28x28 uint8 image styled like the
%   DigitDataset/MNIST: tight crop, thicker strokes, fit into 20x20, centred.
out = [];
if nnz(mask) < 15, return; end
% bounding box ignoring the outer 1% of ink mass (stray specks)
rm = cumsum(sum(mask, 2)) / nnz(mask);
cm = cumsum(sum(mask, 1)) / nnz(mask);
r1 = find(rm >= 0.01, 1); r2 = find(rm >= 0.99, 1);
c1 = find(cm >= 0.01, 1); c2 = find(cm >= 0.99, 1);
B = ink(r1:r2, c1:c2) .* mask(r1:r2, c1:c2);
[h, w] = size(B);
m = max(h, w);
if m < 4, return; end
v = max(1, round(m / 20 * 0.8));                 % stroke thickening
B = movmax(movmax(B, v, 1), v, 2);
S = zeros(m);
S(floor((m-h)/2) + (1:h), floor((m-w)/2) + (1:w)) = B;
S = resize_square(S, 20);
S = (S / max(S(:))) .^ 0.7;
out = zeros(28);
out(5:24, 5:24) = S;
out = min(max(out, 0), 1);
if ~darkBackground, out = 1 - out; end
out = uint8(round(out * 255));
end
