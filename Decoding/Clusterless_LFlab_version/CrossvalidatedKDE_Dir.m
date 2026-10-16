function [results] = CrossvalidatedKDE_Dir(target_dir, varargin)
    % Apply the default cross-validated KDE given a directory

    % The following arguments are processed via varargin with the shown defaults

    % A conda environment to activate before running the script (if empty, not activated)
    CONDA_ENV = '';
    % A path to the python script to run
    SCRIPT = fullfile(fileparts(mfilename('fullpath')), 'CrossvalidatedKDE.py');
    % A temporal resolution to filter the decoding at
    RESOLUTION = 0.05;
    % Filter the spike estimates at the resolution ?
    FILTER = true;
    % Number of stimulus bins per dimension (large values (>64) are not recommended for multidim data)
    BINS = 32;
    % Attempt to use the GPU?
    GPU = false;
    % Apply a mask to the training data? (running speed)
    TRAINING_MASK = true;
    % Number of cross-validation folds
    FOLDS = 3;
    % Should the zero cluster be included in decoding?
    UNLABELED = false;
    % Should the spike features be cached in the target directory?
    CACHE_FEATURES = true;
    % Cell array of spike features to use
    %   {} uses defaults in AutoExtractSpikeFeatures_Dir
    %   Changes may require caching to be set to false to update properly
    FEATURES = {};
    % A specification of sensor types to ignore e.g. ('TT' or 'Si')
    %   case insensitive, since tetrodes and probes are often in different
    %   areas, if there are dual recordings one should likely be specified
    IGNORE_SENSORS = '';
    % Specify a single dimension to decode from (e.g. 1, 2)
    %   0 does both dimensions
    STIMULUS_1D = 0;
    % Specify a custom stimulus data tsd
    STIMULUS_TSD = [];
    % Specify a custom spike feature data set
    %    see spike feature extraction functions for formatting
    SPIKE_DATA = [];
    
    process_varargin(varargin);

    if ~exist('target_dir', 'var') || isempty(target_dir)
        target_dir = pwd();
    end

    if isempty(STIMULUS_TSD)
        disp('Loading stimulus data...')
        stimulus_data = LoadVideoTrackingData_Dir(target_dir);
    else
        disp('Using custom stimulus data tsd...')
        stimulus_data = STIMULUS_TSD;
    end
    if STIMULUS_1D
        stimulus_data.D = stimulus_data.D(:, STIMULUS_1D);
    end
    
    % Get spike features
    if isempty(SPIKE_DATA)
        disp('Loading spike features...')
        spike_data = AutoExtractSpikeFeatures_Dir(target_dir, FEATURES, CACHE_FEATURES);
    else
        disp('Using custom spike feature data...')
        spike_data = SPIKE_DATA;
    end
    
    % Generate data file paths
    output_path = fullfile(target_dir, ['results-' replace(char(datetime), ':', '.') '.mat']);
    stimulus_path = fullfile(target_dir, 'stimulus_data.mat');
    spike_path = fullfile(target_dir, 'spike_data.mat');
    
    disp('Writing data to disk...')
    SaveTSD_HDF5(stimulus_data, stimulus_path);
    SaveSpikeFeatures(target_dir, spike_data, [], [], spike_path);

    % Build script execution string...
    % Positional arguments
    argstring = ['"', stimulus_path, '" "', spike_path, '" "', output_path, '" '];
    % Arguments with values
    argstring = [argstring '-spatial_res ' num2str(BINS) ' '];
    argstring = [argstring '-temporal_res ' num2str(RESOLUTION) ' ']; 
    argstring = [argstring '-folds ' num2str(FOLDS) ' '];
    if ~isempty(IGNORE_SENSORS)
        argstring = [argstring '-ignore_stype ' IGNORE_SENSORS ' '];
    end
    % Flag arguments
    if GPU,             argstring = [argstring '--gpu '];           end
    if ~FILTER,         argstring = [argstring '--nofilter '];      end
    if ~TRAINING_MASK,  argstring = [argstring '--notrainmask '];   end
    if UNLABELED,       argstring = [argstring '--unlabeled '];     end
    
    % Add the conda environment activation if requested
    exec_str = [['python ' SCRIPT, ' '], argstring];
    if ~isempty(CONDA_ENV), exec_str = ['activate ' CONDA_ENV ' && ' exec_str]; end
    
    disp(['Running python script at ' SCRIPT])
    python_status = system(exec_str);
    
    if python_status
        error(['The Python backend script failed to execute. Execution string: ' exec_str])
    end

    disp('Loading results from disk...')
    results = load(output_path);
end