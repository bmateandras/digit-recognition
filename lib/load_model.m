function [net, file] = load_model(modelsDir)
%LOAD_MODEL Load the feedback-adapted model if it exists, otherwise the selected best model.
file = fullfile(modelsDir, 'adapted_model.mat');
if ~isfile(file), file = fullfile(modelsDir, 'best_model.mat'); end
if ~isfile(file), error('No model found in %s. Run step2_train_evaluate.m first.', modelsDir); end
S = load(file, 'net');
net = S.net;
fprintf('Loaded %s\n', file);
end
