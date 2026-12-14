%% STEP 1 - Turn photos of handwritten sheets into 28x28 training/test samples
% Put photos of sheets with 10 rows x 10 digits into grids/train and grids/test
% (row 1 = ten 0s, row 2 = ten 1s, ..., row 10 = ten 9s).
%
% LAYOUT = 'auto' (config.m): rows and digits are found automatically - plain or
% squared paper works, no frame needed. If a sheet cannot be read cleanly, you are
% asked to click the 4 corners of its frame instead (cached in grids/corners.mat).
%
% Output: data/own_train/<digit>/*.png, data/own_test/<digit>/*.png,
%         results/check_<photo>.png (what was detected), results/own_*_samples.png

clear; close all; clc;
config;
if ~isfolder(RESULTS_DIR), mkdir(RESULTS_DIR); end
darkBackground = dataset_is_dark(DIGIT_DATASET);

cornerFile = fullfile('grids', 'corners.mat');
if isfile(cornerFile), load(cornerFile, 'corners'); else, corners = struct(); end

sets = {GRID_TRAIN_DIR, OWN_TRAIN_DIR, 'own_train_samples.png';
        GRID_TEST_DIR,  OWN_TEST_DIR,  'own_test_samples.png'};
for s = 1:size(sets, 1)
    [gridDir, outDir, overview] = sets{s, :};
    photos = [dir(fullfile(gridDir, '*.jpg')); dir(fullfile(gridDir, '*.jpeg')); dir(fullfile(gridDir, '*.png'))];
    if isempty(photos), error('No photos found in %s', gridDir); end
    if isfolder(outDir), rmdir(outDir, 's'); end
    for d = 0:9, mkdir(fullfile(outDir, num2str(d))); end

    tiles = zeros(GRID_ROWS * 28, 0);
    nSaved = 0;
    for p = 1:numel(photos)
        name = photos(p).name;
        tag = erase(name, '.');
        G = to_double(read_photo(fullfile(photos(p).folder, name)));
        key = matlab.lang.makeValidName(name);

        digits = {};
        if strcmp(LAYOUT, 'auto') && ~isfield(corners, key)
            Gs = flatten_background(shrink_image(G, 1200));
            [digits, boxes, nFixed] = read_grid_auto(Gs, GRID_ROWS, GRID_COLS, darkBackground);
            if nFixed > MAX_FIXED_ROWS
                fprintf('%s: automatic reading needed corrections in %d rows -> using frame corners.\n', name, nFixed);
                digits = {};
            else
                fprintf('%s: read automatically (%d row(s) corrected).\n', name, nFixed);
                save_check_auto(Gs, boxes, fullfile(RESULTS_DIR, ['check_' tag '.png']), name);
            end
        end
        if isempty(digits)                         % frame mode
            if ~isfield(corners, key)
                corners.(key) = click_corners(G, name);
                save(cornerFile, 'corners');
            end
            W = warp_quad(G, corners.(key), WARP_SIZE);
            digits = cell(GRID_ROWS, GRID_COLS);
            ch = WARP_SIZE / GRID_ROWS; cw = WARP_SIZE / GRID_COLS;
            for r = 1:GRID_ROWS
                for c = 1:GRID_COLS
                    rr = round((r-1)*ch + CELL_MARGIN*ch) + 1 : round(r*ch - CELL_MARGIN*ch);
                    cc = round((c-1)*cw + CELL_MARGIN*cw) + 1 : round(c*cw - CELL_MARGIN*cw);
                    [ink, mask] = ink_mask(W(rr, cc));
                    digits{r, c} = crop_to_28(ink, mask, darkBackground);
                end
            end
            save_check_frame(W, GRID_ROWS, GRID_COLS, fullfile(RESULTS_DIR, ['check_' tag '.png']), name);
        end

        % save samples: row r holds digit r-1
        block = zeros(GRID_ROWS * 28, GRID_COLS * 28);
        for r = 1:GRID_ROWS
            for c = 1:GRID_COLS
                img = digits{r, c};
                if isempty(img)
                    fprintf('  %s: no digit at row %d, position %d (skipped)\n', name, r, c);
                    continue;
                end
                imwrite(img, fullfile(outDir, num2str(r-1), sprintf('%s_r%02d_c%02d.png', tag, r, c)));
                block((r-1)*28 + (1:28), (c-1)*28 + (1:28)) = to_double(img);
                nSaved = nSaved + 1;
            end
        end
        tiles = [tiles, block]; %#ok<AGROW>
    end
    imwrite(tiles, fullfile(RESULTS_DIR, overview));
    fprintf('%s: %d samples from %d photo(s).\n\n', outDir, nSaved, numel(photos));
end
fprintf('Done. Check results/check_*.png and results/own_*_samples.png, then run step2.\n');

function c = click_corners(G, name)
fig = figure('Name', 'Click the 4 corners of the frame');
imagesc(G); colormap(gray(256)); axis image off;
title({name, 'Click the corners of the outer frame in this order:', ...
    'top-left, top-right, bottom-right, bottom-left  (as the digits are written)'}, 'Interpreter', 'none');
c = zeros(4, 2); lbl = {'TL', 'TR', 'BR', 'BL'};
hold on;
for i = 1:4
    [x, y] = ginput(1);
    c(i, :) = [x y];
    plot(x, y, 'r+', 'MarkerSize', 16, 'LineWidth', 2);
    text(x + 10, y + 10, lbl{i}, 'Color', 'r', 'FontSize', 14, 'FontWeight', 'bold');
end
pause(0.4); close(fig);
end

function save_check_auto(G, boxes, file, name)
fig = figure('Visible', 'off', 'Position', [0 0 900 900]);
imagesc(G); colormap(gray(256)); axis image off; hold on;
for r = 1:size(boxes, 1)
    for c = 1:size(boxes, 2)
        b = boxes{r, c};
        if isempty(b), continue; end
        rectangle('Position', [b(3) b(1) b(4)-b(3) b(2)-b(1)], 'EdgeColor', 'r');
        text(b(3), b(1), num2str(r-1), 'Color', 'r', 'FontSize', 7, 'VerticalAlignment', 'top');
    end
end
title(sprintf('%s - every digit should have one box, labelled with its row digit', name), 'Interpreter', 'none');
saveas(fig, file); close(fig);
end

function save_check_frame(W, nR, nC, file, name)
fig = figure('Visible', 'off');
imagesc(W); colormap(gray(256)); axis image off; hold on;
n = size(W, 1);
for k = 0:nR, plot([1 n], [1 1]*k*n/nR, 'r'); end
for k = 0:nC, plot([1 1]*k*n/nC, [1 n], 'r'); end
title(sprintf('%s (rectified) - red lines should match the grid', name), 'Interpreter', 'none');
saveas(fig, file); close(fig);
end
