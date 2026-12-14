%CONFIG Settings shared by all scripts. Edit here only.
addpath(fullfile(fileparts(mfilename('fullpath')), 'lib'));

% --- Your handwriting -------------------------------------------------------
GRID_TRAIN_DIR = fullfile('grids', 'train');   % photos of filled grids used for training
GRID_TEST_DIR  = fullfile('grids', 'test');    % photos written separately, used ONLY for testing
GRID_ROWS      = 10;                           % row r contains digit r-1 (0..9)
GRID_COLS      = 10;                           % samples per digit in one grid
LAYOUT         = 'auto';  % 'auto': find rows/digits automatically (no frame needed),
                         %         falls back to clicking frame corners if that fails
                         % 'frame': always click the 4 corners of a drawn frame
MAX_FIXED_ROWS = 2;      % auto mode is rejected if more rows than this needed correcting
CELL_MARGIN    = 0.06;   % frame mode: fraction trimmed from each cell edge
WARP_SIZE      = 1000;   % frame mode: grid is rectified to WARP_SIZE x WARP_SIZE px

% --- Data folders (created by the scripts) ---------------------------------
OWN_TRAIN_DIR  = fullfile('data', 'own_train');   % 28x28 samples, one folder per digit
OWN_TEST_DIR   = fullfile('data', 'own_test');
FEEDBACK_DIR   = fullfile('data', 'feedback');    % corrections collected by the demos
RESULTS_DIR    = 'results';
MODELS_DIR     = 'models';

% --- Benchmark dataset (ships with Deep Learning Toolbox) -------------------
DIGIT_DATASET  = fullfile(matlabroot, 'toolbox', 'nnet', 'nndemos', 'nndatasets', 'DigitDataset');

% --- Experiment -------------------------------------------------------------
FILTERS        = [8 16 32];   % filters per convolutional block
EPOCHS         = 6;
SEEDS          = [1 2 3];     % every method is trained with each seed
OWN_VAL_SHARE  = 0.2;         % share of own TRAIN samples held out for model selection
OVERSAMPLE     = 20;          % how many times own samples are repeated (method C)
REPLAY_SIZE    = 2000;        % old images mixed into fine-tuning (method D)
