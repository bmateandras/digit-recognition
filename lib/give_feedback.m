function net = give_feedback(net, digits, predicted, cfg)
%GIVE_FEEDBACK Ask whether the prediction was right; store the labelled digits
%   and, if anything was wrong, fine-tune the network on all feedback + own
%   samples (with a replay set of benchmark images) and save it as
%   models/adapted_model.mat. models/best_model.mat is never modified.
%   cfg: struct with FEEDBACK_DIR, OWN_TRAIN_DIR, DIGIT_DATASET, MODELS_DIR, REPLAY_SIZE
n = numel(digits);
guess = strjoin(predicted, '');
answer = inputdlg(sprintf(['Prediction: %s\n\nPress OK if correct.\n' ...
    'Otherwise type the correct number (%d digits) and press OK.\n' ...
    '(Cancel = do not store this example)'], guess, n), 'Was I right?', [1 45], {char(guess)});
if isempty(answer), return; end
truth = strtrim(string(answer{1}));
if strlength(truth) ~= n || ~all(isstrprop(char(truth), 'digit'))
    warndlg(sprintf('Please type exactly %d digits. This example was not stored.', n));
    return;
end
truthDigits = string(num2cell(char(truth)));
stamp = char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'));
for k = 1:n
    folder = fullfile(cfg.FEEDBACK_DIR, char(truthDigits(k)));
    if ~isfolder(folder), mkdir(folder); end
    imwrite(digits{k}, fullfile(folder, sprintf('fb_%s_%d.png', stamp, k)));
end
nWrong = sum(truthDigits ~= predicted);
if nWrong == 0
    fprintf('Thanks! Stored %d confirmed digit(s).\n', n);
    return;
end

fprintf('%d digit(s) were wrong. Fine-tuning...\n', nWrong);
fb = imageDatastore(cfg.FEEDBACK_DIR, 'IncludeSubfolders', true, 'LabelSource', 'foldernames');
ownFiles = fb.Files; ownLabels = string(fb.Labels);
if isfolder(cfg.OWN_TRAIN_DIR)
    own = imageDatastore(cfg.OWN_TRAIN_DIR, 'IncludeSubfolders', true, 'LabelSource', 'foldernames');
    ownFiles = [ownFiles; own.Files]; ownLabels = [ownLabels; string(own.Labels)];
end
bench = imageDatastore(cfg.DIGIT_DATASET, 'IncludeSubfolders', true, 'LabelSource', 'foldernames');
idx = randperm(numel(bench.Files), min(cfg.REPLAY_SIZE, numel(bench.Files)));
t0 = tic;
net = fine_tune(net, ownFiles, ownLabels, bench.Files(idx), bench.Labels(idx), 3);
save(fullfile(cfg.MODELS_DIR, 'adapted_model.mat'), 'net');

after = strings(1, n);
for k = 1:n, after(k) = string(classify(net, digits{k})); end
msg = sprintf('Fine-tuned in %.0f s on %d feedback samples. On this image I now predict: %s (correct: %s)', ...
    toc(t0), numel(fb.Files), strjoin(after, ''), truth);
fprintf('%s\n', msg);
msgbox(msg, 'Learned');
end
