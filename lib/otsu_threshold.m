function t = otsu_threshold(X)
%OTSU_THRESHOLD Otsu's threshold for values in [0,1] (no Image Processing Toolbox).
cnt = histcounts(X(:), linspace(0, 1, 257));
p = cnt / sum(cnt);
omega = cumsum(p);
mu = cumsum(p .* (1:256));
sigma = (mu(end) * omega - mu).^2 ./ (omega .* (1 - omega));
sigma(~isfinite(sigma)) = 0;
[~, idx] = max(sigma);
t = (idx - 0.5) / 256;
end
