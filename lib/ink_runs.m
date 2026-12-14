function [s, e] = ink_runs(v, gap)
%INK_RUNS Start/end indices of runs of true values in v, merging runs that are
%   separated by fewer than gap false values.
d = diff([0 v(:)' 0]);
s = find(d == 1); e = find(d == -1) - 1;
k = 1;
while k < numel(s)
    if s(k+1) - e(k) - 1 < gap
        e(k) = e(k+1); s(k+1) = []; e(k+1) = [];
    else
        k = k + 1;
    end
end
end
