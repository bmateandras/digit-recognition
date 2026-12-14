function D = to_double(I)
%TO_DOUBLE Convert an image to double in [0,1] and to grayscale if needed.
%   Works without the Image Processing Toolbox.
if isinteger(I)
    D = double(I) / double(intmax(class(I)));
else
    D = double(I);
end
if size(D, 3) >= 3
    D = 0.2989 * D(:,:,1) + 0.5870 * D(:,:,2) + 0.1140 * D(:,:,3);
end
end
