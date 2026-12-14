%% STEP 2 - Train, select and evaluate
% Compares four ways of using your own handwriting, each trained with several
% random seeds:
%   A  Baseline        - trained on the DigitDataset only
%   B  + own samples   - DigitDataset + your training samples, added as-is
%   C  + oversampled   - your samples repeated OVERSAMPLE times, with augmentation
%   D  Fine-tuned      - model A fine-tuned on your samples + a replay set of old images
%
% Data splits (nothing is used twice):
%   bench-train / bench-val : 80/20 split of the DigitDataset
%   own-train  / own-val    : split of your grids/train samples (OWN_VAL_SHARE)
%   own-test                : your grids/test samples, written separately
%
% The final model is chosen on own-val. own-test is used only to report results,
% never for any decision, so the reported test accuracy is not optimistic.
%
% Output: results/runs.csv, results/summary.csv, figures, models/best_model.mat;
%         then calls step3_report (confusion matrix, mistakes, results/RESULTS.md)

clear; close all; clc;
config;
for f = {RESULTS_DIR, MODELS_DIR}, if ~isfolder(f{1}), mkdir(f{1}); end, end

%% Data
rng(0);
bench = imageDatastore(DIGIT_DATASET, 'IncludeSubfolders', true, 'LabelSource', 'foldernames');
classes = categories(bench.Labels);
[benchTrain, benchVal] = splitEachLabel(bench, 0.8, 'randomize');
own = imageDatastore(OWN_TRAIN_DIR, 'IncludeSubfolders', true, 'LabelSource', 'foldernames');
[ownVal, ownTrain] = splitEachLabel(own, OWN_VAL_SHARE, 'randomize');
ownTest = imageDatastore(OWN_TEST_DIR, 'IncludeSubfolders', true, 'LabelSource', 'foldernames');
inSize = size(readimage(bench, 1)); inSize = [inSize(1:2) 1];
fprintf('bench-train %d | bench-val %d | own-train %d | own-val %d | own-test %d\n', ...
    numel(benchTrain.Files), numel(benchVal.Files), numel(ownTrain.Files), ...
    numel(ownVal.Files), numel(ownTest.Files));

layers = build_cnn(inSize, FILTERS, numel(classes));
baseOpts = {'sgdm', 'InitialLearnRate', 0.01, 'Momentum', 0.9, 'MaxEpochs', EPOCHS, ...
    'MiniBatchSize', 128, 'Shuffle', 'every-epoch', 'Verbose', false, 'Plots', 'none'};

methods = ["A  Baseline (DigitDataset only)", "B  + own samples (as-is)", ...
           sprintf("C  + own samples x%d, augmented", OVERSAMPLE), "D  Baseline fine-tuned on own samples"];
nM = numel(methods); nS = numel(SEEDS);
accBench = zeros(nM, nS); accVal = zeros(nM, nS); accTest = zeros(nM, nS);
nets = cell(nM, nS); trainTime = zeros(nM, nS);

%% Training
for s = 1:nS
    seed = SEEDS(s);
    for m = 1:nM
        fprintf('\n[seed %d] %s ... ', seed, methods(m));
        rng(seed); t0 = tic;
        switch m
            case 1   % A
                net = trainNetwork(benchTrain, layers, trainingOptions(baseOpts{:}));
            case 2   % B
                ds = make_datastore([benchTrain.Files; ownTrain.Files], ...
                    [benchTrain.Labels; ownTrain.Labels], classes);
                net = trainNetwork(ds, layers, trainingOptions(baseOpts{:}));
            case 3   % C
                files  = [benchTrain.Files; repmat(ownTrain.Files, OVERSAMPLE, 1)];
                labels = [benchTrain.Labels; repmat(ownTrain.Labels, OVERSAMPLE, 1)];
                ds = make_datastore(files, labels, classes);
                aug = augmentedImageDatastore(inSize(1:2), ds, 'DataAugmentation', digit_augmenter());
                net = trainNetwork(aug, layers, trainingOptions(baseOpts{:}));
            case 4   % D: start from this seed's baseline
                idx = randperm(numel(benchTrain.Files), REPLAY_SIZE);
                net = fine_tune(nets{1, s}, ownTrain.Files, ownTrain.Labels, ...
                    benchTrain.Files(idx), benchTrain.Labels(idx), 3);
        end
        trainTime(m, s) = toc(t0);
        nets{m, s} = net;
        accBench(m, s) = accuracy(net, benchVal);
        accVal(m, s)   = accuracy(net, ownVal);
        accTest(m, s)  = accuracy(net, ownTest);
        fprintf('bench-val %.1f%% | own-val %.1f%% | own-test %.1f%% | %.0f s', ...
            100*accBench(m,s), 100*accVal(m,s), 100*accTest(m,s), trainTime(m,s));
    end
end
fprintf('\n');

%% Model selection on own-val (NOT on the test set)
[~, bestM] = max(mean(accVal, 2) + 1e-3 * mean(accBench, 2));
[~, bestS] = max(accVal(bestM, :) + 1e-3 * accBench(bestM, :));
net = nets{bestM, bestS};
predTest = classify(net, ownTest);
nTest = numel(ownTest.Files);
kTest = sum(string(predTest) == string(ownTest.Labels));
[lo, hi] = wilson_ci(kTest, nTest);
save(fullfile(MODELS_DIR, 'best_model.mat'), 'net');
fprintf('Selected on own-val: %s (seed %d)\n', methods(bestM), SEEDS(bestS));
fprintf('Its own-test accuracy: %.1f%% (%d/%d), 95%% CI %.1f-%.1f%%\n', 100*kTest/nTest, kTest, nTest, 100*lo, 100*hi);

%% Tables
runs = table(repelem(methods', nS), repmat(SEEDS', nM, 1), ...
    reshape(100*accBench', [], 1), reshape(100*accVal', [], 1), reshape(100*accTest', [], 1), ...
    reshape(trainTime', [], 1), 'VariableNames', ...
    {'Method', 'Seed', 'BenchVal', 'OwnVal', 'OwnTest', 'TrainSeconds'});
writetable(runs, fullfile(RESULTS_DIR, 'runs.csv'));
summary = table(methods', 100*mean(accBench, 2), 100*mean(accVal, 2), ...
    100*mean(accTest, 2), 100*std(accTest, 0, 2), mean(trainTime, 2), 'VariableNames', ...
    {'Method', 'BenchVal_mean', 'OwnVal_mean', 'OwnTest_mean', 'OwnTest_std', 'TrainSeconds_mean'});
writetable(summary, fullfile(RESULTS_DIR, 'summary.csv'));
disp(summary);

%% Figures
% 1) own-test accuracy per method (mean +- std over seeds)
fig = figure('Position', [100 100 820 380]);
mu = 100*mean(accTest, 2); sd = 100*std(accTest, 0, 2);
barh(flipud(mu), 0.55, 'FaceColor', [0.15 0.49 0.88], 'EdgeColor', 'none'); hold on;
errorbar(flipud(mu), (1:nM)', flipud(sd), 'horizontal', 'k.', 'LineWidth', 1);
for m = 1:nM
    text(mu(m) + sd(m) + 1, nM - m + 1, sprintf('%.1f%%', mu(m)), 'VerticalAlignment', 'middle');
end
set(gca, 'YTick', 1:nM, 'YTickLabel', flipud(methods'), 'TickLabelInterpreter', 'none');
xlim([0 105]); xlabel('accuracy on own handwriting, test set [%]'); grid on; box off;
title(sprintf('Own-handwriting test accuracy (%d test images, mean \\pm std over %d seeds)', nTest, nS));
saveas(fig, fullfile(RESULTS_DIR, 'own_test_accuracy.png'));

% 2) benchmark accuracy (does adapting to your handwriting hurt the benchmark?)
fig = figure('Position', [100 100 820 300]);
mb = 100*mean(accBench, 2);
barh(flipud(mb), 0.55, 'FaceColor', [0.55 0.55 0.6], 'EdgeColor', 'none');
for m = 1:nM, text(mb(m) + 0.3, nM - m + 1, sprintf('%.2f%%', mb(m)), 'VerticalAlignment', 'middle'); end
set(gca, 'YTick', 1:nM, 'YTickLabel', flipud(methods'), 'TickLabelInterpreter', 'none');
xlim([min(mb) - 5, 101]); xlabel('accuracy on DigitDataset validation split [%]'); grid on; box off;
title('Benchmark accuracy (checks that nothing was forgotten)');
saveas(fig, fullfile(RESULTS_DIR, 'benchmark_accuracy.png'));

%% Confusion matrix, mistakes and RESULTS.md
step3_report;

function a = accuracy(net, ds)
a = mean(string(classify(net, ds)) == string(ds.Labels));
end
