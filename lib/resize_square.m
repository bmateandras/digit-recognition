function B = resize_square(A, n)
%RESIZE_SQUARE Resize a square matrix to n x n with anti-aliasing (no toolbox).
m = size(A, 1);
k = max(1, floor(m / n));
if k > 1, A = conv2(A, ones(k) / k^2, 'same'); end
[X, Y] = meshgrid(linspace(1, m, n));
B = interp2(A, X, Y, 'linear');
end
