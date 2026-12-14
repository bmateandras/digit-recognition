function W = warp_quad(G, corners, outSize)
%WARP_QUAD Perspective-correct a quadrilateral region into an outSize x outSize square.
%   G       - grayscale image (double)
%   corners - 4x2 [x y] in order: top-left, top-right, bottom-right, bottom-left
%   Uses a homography estimated with the direct linear transform (base MATLAB only).
dst = [1 1; outSize 1; outSize outSize; 1 outSize];
H = homography(dst, corners);                 % maps output pixels -> input pixels
[X, Y] = meshgrid(1:outSize, 1:outSize);
P = H * [X(:)'; Y(:)'; ones(1, numel(X))];
u = reshape(P(1,:) ./ P(3,:), outSize, outSize);
v = reshape(P(2,:) ./ P(3,:), outSize, outSize);
W = interp2(G, u, v, 'linear', median(G(:)));
end

function H = homography(from, to)
% Solve for H such that to ~ H * from (4 point correspondences)
A = zeros(8, 8); b = zeros(8, 1);
for i = 1:4
    x = from(i,1); y = from(i,2); u = to(i,1); v = to(i,2);
    A(2*i-1, :) = [x y 1 0 0 0 -u*x -u*y];  b(2*i-1) = u;
    A(2*i,   :) = [0 0 0 x y 1 -v*x -v*y];  b(2*i)   = v;
end
h = A \ b;
H = reshape([h; 1], 3, 3)';
end
