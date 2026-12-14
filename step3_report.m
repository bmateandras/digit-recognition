%% STEP 3 - Report: confusion matrix, mistakes and results/RESULTS.md
% Uses results/runs.csv and models/best_model.mat written by step2 (no retraining),
% so it can be re-run on its own at any time.

clear; close all; clc;
config;
runs = readtable(fullfile(RESULTS_DIR, 'runs.csv'), 'TextType', 'string');
methods = unique(runs.Method, 'stable');
nM = numel(methods); seeds = unique(runs.Seed, 'stable'); nS = numel(seeds);
pick = @(col, m) runs.(col)(runs.Method == methods(m));

% selection rule (same as step2): best mean own-validation accuracy
score = arrayfun(@(m) mean(pick('OwnVal', m)) + 1e-3 * mean(pick('BenchVal', m)), 1:nM);
[~, bestM] = max(score);
v = pick('OwnVal', bestM) + 1e-3 * pick('BenchVal', bestM);
s = pick('Seed', bestM);
[~, i] = max(v); bestSeed = s(i);
bestName = strtrim(extractAfter(methods(bestM), 1));

S = load(fullfile(MODELS_DIR, 'best_model.mat'), 'net'); net = S.net;
ownTest = imageDatastore(OWN_TEST_DIR, 'IncludeSubfolders', true, 'LabelSource', 'foldernames');
own = imageDatastore(OWN_TRAIN_DIR, 'IncludeSubfolders', true, 'LabelSource', 'foldernames');
nOwn = numel(own.Files); nVal = sum(round(OWN_VAL_SHARE * countEachLabel(own).Count));
predTest = classify(net, ownTest);
truth = string(ownTest.Labels); pred = string(predTest);
nTest = numel(truth); kTest = sum(pred == truth);
[lo, hi] = wilson_ci(kTest, nTest);
fprintf('Selected: %s (seed %d) - own test %.1f%% (%d/%d), 95%% CI %.1f-%.1f%%\n', ...
    bestName, bestSeed, 100*kTest/nTest, kTest, nTest, 100*lo, 100*hi);

% confusion matrix
fig = figure('Position', [100 100 620 560]);
cm = confusionchart(categorical(truth), categorical(pred), 'RowSummary', 'row-normalized');
cm.Title = sprintf('Selected model (%s) on own test set: %d/%d correct', bestName, kTest, nTest);
cm.XLabel = 'Predicted digit'; cm.YLabel = 'True digit';
saveas(fig, fullfile(RESULTS_DIR, 'confusion_selected.png'));

% mistakes
wrong = find(pred ~= truth);
if ~isempty(wrong)
    k = min(numel(wrong), 24); nc = min(k, 6); nr = ceil(k / nc);
    fig = figure('Position', [100 100 150*nc 170*nr]);
    for j = 1:k
        subplot(nr, nc, j);
        imagesc(imread(ownTest.Files{wrong(j)})); colormap(gray(256)); axis image off;
        title(sprintf('true %s, pred %s', truth(wrong(j)), pred(wrong(j))), 'FontSize', 10);
    end
    saveas(fig, fullfile(RESULTS_DIR, 'mistakes_selected.png'));
end

% RESULTS.md
fid = fopen(fullfile(RESULTS_DIR, 'RESULTS.md'), 'w', 'n', 'UTF-8');
fprintf(fid, '## Results\n\n');
fprintf(fid, ['Data: DigitDataset (10,000 images, 80/20 train/validation split); %d own samples from 3 training sheets ' ...
    '(%d for training, %d held out for model selection); **%d own test samples from a separately written sheet**, ' ...
    'used only for reporting.\n\n'], nOwn, nOwn - nVal, nVal, nTest);
fprintf(fid, 'Every strategy was trained with %d random seeds (values: mean accuracy; test: mean ± std).\n\n', nS);
fprintf(fid, '| Strategy | Benchmark val. | Own val. | **Own test** | Training time |\n|---|---:|---:|---:|---:|\n');
for m = 1:nM
    t = pick('OwnTest', m);
    fprintf(fid, '| %s | %.1f%% | %.1f%% | **%.1f%% ± %.1f** | %.0f s |\n', strtrim(extractAfter(methods(m), 1)), ...
        mean(pick('BenchVal', m)), mean(pick('OwnVal', m)), mean(t), std(t), mean(pick('TrainSeconds', m)));
end
fprintf(fid, '\nModel selected on the own validation split: **%s** (seed %d). ', bestName, bestSeed);
fprintf(fid, 'Accuracy on the separately written test sheet: **%.0f%%** (%d/%d, 95%% Wilson CI %.1f–%.1f%%).\n\n', ...
    100*kTest/nTest, kTest, nTest, 100*lo, 100*hi);
fprintf(fid, '![Own test accuracy](results/own_test_accuracy.png)\n\n![Benchmark accuracy](results/benchmark_accuracy.png)\n\n');
fprintf(fid, '![Confusion matrix](results/confusion_selected.png)\n');
fclose(fid);
fprintf('Wrote results/RESULTS.md, confusion_selected.png, mistakes_selected.png\n');
