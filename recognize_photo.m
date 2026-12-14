%% Recognise a handwritten number in a photo (one or more digits), with feedback learning
% Pick a photo; the digits are separated left to right and classified.
% Leave a small gap between digits. After the prediction you can confirm or
% correct it; corrections are used to fine-tune the model (models/adapted_model.mat).
% To go back to the original model, delete models/adapted_model.mat.

clear; close all; clc;
config;
cfg = struct('FEEDBACK_DIR', FEEDBACK_DIR, 'OWN_TRAIN_DIR', OWN_TRAIN_DIR, ...
    'DIGIT_DATASET', DIGIT_DATASET, 'MODELS_DIR', MODELS_DIR, 'REPLAY_SIZE', REPLAY_SIZE);
net = load_model(MODELS_DIR);
classes = string(net.Layers(end).Classes);
darkBackground = dataset_is_dark(DIGIT_DATASET);

while true
    [file, folder] = uigetfile({'*.jpg;*.jpeg;*.png;*.bmp', 'Images'}, ...
        'Choose a photo of a handwritten number (Cancel = quit)');
    if isequal(file, 0), break; end
    F = read_photo(fullfile(folder, file));
    G = flatten_background(shrink_image(to_double(F), 500));
    digits = segment_digits(G, darkBackground);
    n = numel(digits);
    if n == 0
        warndlg('No digits found. Use a thicker, darker pen on plain white paper.'); continue;
    end
    [labels, scores] = classify(net, cat(4, digits{:}));
    predicted = string(labels)';
    [p, order] = sort(scores, 2, 'descend');

    figure('Name', 'Recognition', 'Position', [100 100 max(600, 170*n) 560]);
    subplot(2, 1, 1); imagesc(F); axis image off;
    if size(F, 3) == 1, colormap(gca, gray(256)); end
    title(sprintf('Recognised number:  %s', strjoin(predicted, '')), 'FontSize', 18);
    for k = 1:n
        subplot(2, n, n + k);
        imagesc(digits{k}); colormap(gca, gray(256)); axis image off;
        title(sprintf('%s  (%.0f%%)', predicted(k), 100*p(k,1)), 'FontSize', 13);
        xlabel(sprintf('2nd guess: %s', classes(order(k,2))));
    end
    drawnow;
    net = give_feedback(net, digits, predicted, cfg);
end
