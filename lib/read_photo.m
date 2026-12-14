function I = read_photo(file)
%READ_PHOTO imread that respects the EXIF orientation flag of phone photos.
I = imread(file);
try
    info = imfinfo(file);
    if isfield(info, 'Orientation')
        switch info(1).Orientation
            case 3, I = rot90(I, 2);
            case 6, I = rot90(I, -1);
            case 8, I = rot90(I, 1);
        end
    end
catch
end
end
