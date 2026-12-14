function B = shrink_image(A, maxSide)
%SHRINK_IMAGE Downscale so that the longer side is at most maxSide pixels.
[h, w] = size(A);
s = maxSide / max(h, w);
if s >= 1, B = A; return; end
k = max(1, floor(1 / s));
if k > 1, A = conv2(A, ones(k) / k^2, 'same'); end
[X, Y] = meshgrid(linspace(1, w, round(w * s)), linspace(1, h, round(h * s)));
B = interp2(A, X, Y, 'linear');
end
