function layers = build_cnn(inputSize, filters, numClasses)
%BUILD_CNN Small CNN: [conv3x3 -> batchnorm -> ReLU] blocks with 2x2 max pooling
%   between blocks, then a fully connected layer, softmax and classification.
%   filters - number of filters per block, e.g. [8 16 32]
layers = imageInputLayer(inputSize, 'Name', 'input');
for i = 1:numel(filters)
    layers = [layers
        convolution2dLayer(3, filters(i), 'Padding', 'same', 'Name', sprintf('conv_%d', i))
        batchNormalizationLayer('Name', sprintf('bn_%d', i))
        reluLayer('Name', sprintf('relu_%d', i))]; %#ok<AGROW>
    if i < numel(filters)
        layers = [layers; maxPooling2dLayer(2, 'Stride', 2, 'Name', sprintf('pool_%d', i))]; %#ok<AGROW>
    end
end
layers = [layers
    fullyConnectedLayer(numClasses, 'Name', 'fc')
    softmaxLayer('Name', 'softmax')
    classificationLayer('Name', 'output')];
end
