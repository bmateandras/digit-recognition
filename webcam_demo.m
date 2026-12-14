%% Live recognition with the (built-in) webcam, with feedback learning
% Hold a handwritten number inside the green box.
%   SPACE   capture the current frame -> confirm or correct -> fine-tune on mistakes
%   ESC / Q quit
% Needs the free "MATLAB Support Package for USB Webcams" (Add-Ons).
% Click into the window once if key presses are not registered.

clear; close all; clc;
config;
cfg = struct('FEEDBACK_DIR', FEEDBACK_DIR, 'OWN_TRAIN_DIR', OWN_TRAIN_DIR, ...
    'DIGIT_DATASET', DIGIT_DATASET, 'MODELS_DIR', MODELS_DIR, 'REPLAY_SIZE', REPLAY_SIZE);
net = load_model(MODELS_DIR);
darkBackground = dataset_is_dark(DIGIT_DATASET);

try
    cams = webcamlist;
catch
    error('Install the "MATLAB Support Package for USB Webcams" (Home > Add-Ons > Get Add-Ons).');
end
if isempty(cams), error('No camera found. Check Windows camera privacy settings.'); end
cam = webcam(1);
fprintf('Camera: %s\n', cams{1});

F = snapshot(cam);
[H, W, ~] = size(F);
box = [round(W*0.2) round(H*0.3) round(W*0.6) round(H*0.4)];   % [x y width height]

fig = figure('Name', 'Live digit recognition', 'NumberTitle', 'off', 'Color', 'w', ...
    'Position', [80 80 960 640], 'KeyPressFcn', @(src, ev) setappdata(src, 'key', ev.Key));
setappdata(fig, 'key', '');
ax = axes(fig, 'Position', [0 0.07 1 0.86]);
frame = image(ax, F); axis(ax, 'image', 'off'); hold(ax, 'on');
rectangle(ax, 'Position', box, 'EdgeColor', [0.1 0.8 0.2], 'LineWidth', 3);
label = text(ax, box(1), box(2) - 12, '', 'Color', [0.1 0.8 0.2], ...
    'FontSize', 30, 'FontWeight', 'bold', 'VerticalAlignment', 'bottom');
title(ax, 'Hold a number inside the green box   |   SPACE: capture & give feedback   |   ESC / Q: quit');

while ishandle(fig)
    F = snapshot(cam);
    if ~ishandle(fig), break; end
    C = F(box(2):box(2)+box(4)-1, box(1):box(1)+box(3)-1, :);
    G = flatten_background(shrink_image(to_double(C), 400));
    digits = segment_digits(G, darkBackground);
    predicted = strings(1, 0);
    if ~isempty(digits)
        [labels, scores] = classify(net, cat(4, digits{:}));
        predicted = string(labels)';
        set(label, 'String', sprintf('%s   (%.0f%%)', strjoin(predicted, ''), 100*min(max(scores, [], 2))));
    else
        set(label, 'String', '–');
    end
    set(frame, 'CData', F);
    drawnow limitrate;
    if ~ishandle(fig), break; end
    key = getappdata(fig, 'key'); setappdata(fig, 'key', '');
    switch key
        case {'escape', 'q'}
            break;
        case 'space'
            if isempty(digits), warndlg('No number visible in the box right now.'); continue; end
            net = give_feedback(net, digits, predicted, cfg);
    end
end
clear cam;
if ishandle(fig), close(fig); end
