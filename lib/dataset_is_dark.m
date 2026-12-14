function dark = dataset_is_dark(path)
%DATASET_IS_DARK True if the benchmark images are light digits on a dark background.
if ~isfolder(path)
    error('DigitDataset not found at %s (needs Deep Learning Toolbox; or edit DIGIT_DATASET in config.m).', path);
end
ds = imageDatastore(path, 'IncludeSubfolders', true);
m = 0; k = min(50, numel(ds.Files));
for i = 1:k, I = to_double(readimage(ds, i)); m = m + mean(I(:)); end
dark = (m / k) < 0.5;
end
