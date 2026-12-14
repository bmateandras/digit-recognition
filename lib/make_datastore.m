function ds = make_datastore(files, labels, classes)
%MAKE_DATASTORE imageDatastore from an explicit list of files and labels.
ds = imageDatastore(files(:));
ds.Labels = categorical(string(labels(:)), string(classes));
end
