function net = fine_tune(net, ownFiles, ownLabels, replayFiles, replayLabels, epochs)
%FINE_TUNE Continue training an existing network on new (own) samples.
%   The few new samples are repeated and augmented so they are not drowned out,
%   and a random "replay" set of old training images is mixed in so the network
%   does not forget what it already knows (catastrophic forgetting).
if nargin < 6, epochs = 3; end
classes = net.Layers(end).Classes;
repeat = max(5, min(40, round(400 / numel(ownFiles))));
files  = [repmat(ownFiles(:), repeat, 1); replayFiles(:)];
labels = [repmat(string(ownLabels(:)), repeat, 1); string(replayLabels(:))];
ds = make_datastore(files, labels, classes);
inSize = net.Layers(1).InputSize;
aug = augmentedImageDatastore(inSize(1:2), ds, 'DataAugmentation', digit_augmenter());
opts = trainingOptions('sgdm', 'InitialLearnRate', 0.002, 'Momentum', 0.9, ...
    'MaxEpochs', epochs, 'MiniBatchSize', 64, 'Shuffle', 'every-epoch', ...
    'ResetInputNormalization', false, 'Verbose', false, 'Plots', 'none');
net = trainNetwork(aug, net.Layers, opts);
end
