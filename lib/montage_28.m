function M = montage_28(files, nCols)
%MONTAGE_28 Tile 28x28 images into one matrix (no Image Processing Toolbox).
n = numel(files);
nRows = ceil(n / nCols);
M = zeros(nRows * 28, nCols * 28);
for i = 1:n
    r = floor((i-1) / nCols); c = mod(i-1, nCols);
    M(r*28 + (1:28), c*28 + (1:28)) = to_double(imread(files{i}));
end
end
