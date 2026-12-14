function B = flatten_background(A)
%FLATTEN_BACKGROUND Remove shadows / uneven lighting by dividing by a smoothed
%   estimate of the paper brightness (large box filter with mirrored borders).
k = max(15, round(min(size(A)) / 8));
P = [flipud(A(1:k, :)); A; flipud(A(end-k+1:end, :))];
P = [fliplr(P(:, 1:k)), P, fliplr(P(:, end-k+1:end))];
bg = conv2(P, ones(k) / k^2, 'same');
bg = bg(k+1:end-k, k+1:end-k);
B = min(A ./ max(bg, 0.05), 1);
end
