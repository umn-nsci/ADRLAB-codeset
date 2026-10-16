function stimulus_data = LoadVideoTrackingData_Dir(target_dir, time_start, time_end)
% A generalized video tracking data loader that attempts to support as many ADRLAB
% database formats as possible to load stimulus x and y data from a processed data
% directory. The time range specifiers are optional and are set to -1 by default
% which will attempt to get the session start time from the data file (fallback==0) 
% and go to the end of the video tracking data.
% 
% Currently supports:
% - sd (with tsds, as sd.sd or sd.x/sd.y)
% - vt (with/without tsds, as vt.vt, vt.Vt, vt.x/vt.y)
%
% Returns a tsd limited to the time range with nans removed

%% Settings
display_warnings = true;
display_info     = true;

if ~exist(target_dir, 'dir'), error('Target directory "%s" does not exist.', target_dir); end

if  ~exist('time_start','var') || isempty(time_start), time_start = -1; end 
if  ~exist('time_end','var') || isempty(time_end), time_end = -1; end

% Search strings for the files we data from
rundata_from_taskinit = false;
rundata_fileExt = {'*-vt.mat'; '*-sd.mat'};   % Run data file extensions for stimulus info

%% File search
if display_info, fprintf('Loading stimulus data from "%s"\n', target_dir), end

% A function to get all files in a directory matching a string
get_files = @(dirName, strSearch) dir( fullfile(dirName, strSearch) );

for i = 1:numel(rundata_fileExt)
    rundata_file = get_files(target_dir, rundata_fileExt{i});
    if ~isempty(rundata_file), break; end % Exit if a file is found
end

if isempty(rundata_file) && ~rundata_from_taskinit, error('No run data file could be found matching the search "%s"\n', strjoin(rundata_fileExt)); end

% Extract file names
if ~rundata_from_taskinit, rundata_fname = rundata_file.name; end

%% Read stimulus data
% Load data using TaskInit?
if rundata_from_taskinit
    
    pushdir(pwd);
    
    cd(target_dir);
    rundata = TaskInit;
    
    popdir();
    
% Load data directly from file
else
    
    rundata_path = fullfile(target_dir, rundata_fname);
    rundata = load(rundata_path);

    % Load data from an sd file
    if isfield(rundata, 'sd')
        rundata = rundata.sd;

    % Load data from a vt file
    elseif isfield(rundata, 'Vt')
        rundata = rundata.Vt;

        % Special case, ~2010 Vt file without tsds
        if isfield(rundata.x, 'units')
            rundata.x = tsd(rundata.x.t, rundata.x.data);
            rundata.y = tsd(rundata.y.t, rundata.y.data);
        end
        
    elseif isfield(rundata, 'vt')
        rundata = rundata.vt;
        
    elseif isfield(rundata, 'x')
        % rundata is already formatted as we want
    else
        if display_warnings, fprintf(2, 'Unrecognized run data file format at "%s"\n', rundata_path); end
    end
    
end

% put stimulus data into a tsd
%   this is hard-coded to one or two dimensional data
if isfield(rundata, 'x') && isfield(rundata, 'y')
    stimulus_data = tsd(rundata.x.T, [rundata.x.D, rundata.y.D]);
elseif isfield(rundata, 'x') 
    stimulus_data = tsd(rundata.x.T, rundata.x.D);
else
    error('Unknown rundata format, missing x and y fields')
end

% Get the start, end times if asked (and possible)
%   and check for exceeding of bounds
if time_start == -1
    if isfield(rundata, 'SessionStartTime')
        time_start = rundata.SessionStartTime;
    else
        time_start = 0;
    end
else
    if time_start > rundata.x.T(end)
        error('Specified start time exceeds the end time of the stimulus data')
    end
end
if time_end == -1
    time_end = rundata.x.T(end);
else
    if time_end > rundata.x.T(end)
        fprintf('Warning, specified end time exceeds that of the stimulus data')
    end
end

if display_info, fprintf('Stimulus data loaded for range %d to %d\n', time_start, time_end), end

% Restrict the tsd and clear NaNs
stimulus_data = removeNaNs(stimulus_data.restrict(time_start, time_end));
