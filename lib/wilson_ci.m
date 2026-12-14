function [lo, hi] = wilson_ci(k, n)
%WILSON_CI 95% Wilson score interval for a proportion k/n.
z = 1.96;
p = k / n;
c = (p + z^2/(2*n)) / (1 + z^2/n);
h = z * sqrt(p*(1-p)/n + z^2/(4*n^2)) / (1 + z^2/n);
lo = c - h; hi = c + h;
end
