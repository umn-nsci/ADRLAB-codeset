function RunKlustaIntan(dirIn, dirOut, fpath, data_fname, chanMap_fname, params_template_file, probe_file, sen_str, varargin)
% Run Klusta on raw intan data.  Works for both tetrodes and Silicon
% probes as long as you use the correct channel map file.
%
% USAGE
%   RunKlustaIntan(dirIn, dirOut, fpath, data_fname, chanMap_fname, ...
%       config_fname, sen_str, 'OptArgName', OptArgValue);
%
% INPUT
%   dirIn - directory path containing raw Intan files
%   dirOut - directory to write .spikes and .clu files into
%   fpath - directory to generate output Klusta data into
%   data_fname - filename for the single Klusta-format binary data
%   chanMap_fname - filename of channel map
%   params_template_file - filename of the template Klusta parameters file
%   probe_file - filename of the Klusta probe file
%   sen_str - sensor string (e.g. 'TT' or 'Si')
%
% OUTPUT
%   Runs Klusta which generates a .kwik file (spike times and clusters)
%   Writes .spikes and .clu files for each sensor from Klusta output
%
% OPTIONAL ARGUMENTS
%   WriteRawKlusta - whether to write raw klusta data file (default=true)
%   SSN - Rrrr-yyyy-mm-dd string (or experiment name)
%
% NOTES ON READING .kwik FILE FORMAT
%   To see the file hierarchy:
%       h5disp('hybrid_10sec.kwik');
%   To load spike time data (sample #s):
%       ST = h5read('hybrid_10sec.kwik', ...
%           '/channel_groups/0/spikes/time_samples');
%   To load cluster IDs:
%       CID = h5read('hybrid_10sec.kwik', ...
%           '/channel_groups/0/spikes/clusters/main')
%
% Dec 2017
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

%% Optional Args
WriteRawKlusta = true;
SSN = dirIn(end-14:end);
process_varargin(varargin);


%% Check paths

% Check if data_fname is full path
if ~contains(data_fname, '\') %not full path
    data_fname = fullfile(fpath, data_fname);
end

% Check if params_template_file is full path
if ~contains(params_template_file, '\') %not full path
    params_template_file = which(params_template_file);
end

% Check if probe_file is full path
if ~contains(probe_file, '\') %not full path
    probe_file = which(probe_file);
end


%% Convert raw data to Klusta format
if WriteRawKlusta
    ConvertIntanToKlusta(dirIn, data_fname, chanMap_fname);
end


%% Write params file

% Load channel map (for sampling rate for the settings file)
eval(fileread(chanMap_fname));
Nsensors = size(channel_map, 1); %number of sensors

% Write params file using the template
prm_text = fileread(params_template_file);
prm_text = strrep(prm_text, '$EXPERIMENT_NAME', SSN); % Experiment name=SSN
prm_text = strrep(prm_text, '$PROBE_FILE', probe_file); % Probe file
prm_text = strrep(prm_text, '$DATA_FILE', data_fname); % Data filename
prm_text = strrep(prm_text, '$SAMPLE_RATE', num2str(fs)); % Samp rate
prm_text = strrep(prm_text, '$N_CHANNELS', num2str(numel(channel_map))); % Number of channels
params_file = [SSN '.prm'];
full_params_file = fullfile(fpath, params_file);
fid = fopen(full_params_file,'w');
fprintf(fid,'%s',prm_text);
fclose(fid);


%% Run Klusta
tic;
curDir = pwd;
cd(fpath);
eval(['!activate klusta && klusta ' params_file]);
cd(curDir);
toc


%% Synchronize Intan and Matlab time
clkFname = [dirIn filesep 'board-DIN-00.dat'];
dataFname = [dirIn filesep 'board-DIN-01.dat'];
if exist(clkFname, 'file')==2 && exist(dataFname, 'file')==2 %timestamps?
    AT = GenerateSyncedNeuralTimes(clkFname, dataFname); % get time from em
else %otherwise just use default Intan time
    warning('NO TIMESTAMPS FOUND. Using default intan time. YOU WILL NOT BE ABLE TO SYNC TRACKING AND NEURAL DATA!  Hit any key to continue if this is OK.');
    pause;
    inds = strfind(clkFname, filesep);
    dirIn = clkFname(1:inds(end)-1);
    Tname = [dirIn filesep 'time.dat']; %filename for time
    fid = fopen(Tname, 'rb');
    sz = dir(Tname);
    AT = fread(fid, sz.bytes/4, 'int32');
    fclose(fid); %close the file
    AT = double(AT)/fs;
end


%% Generate .spikes and .clu files
kwik_file = fullfile(fpath, [SSN '.kwik']); %output filename
fprintf('Saving .spikes and .clu files from Klusta output...\n');
fprintf('  %s %0.2d / %0.2d ...', sen_str, 0, Nsensors);
for iS = 1:Nsensors
    fprintf('\b\b\b\b\b\b\b\b\b\b\b%0.2d / %0.2d ...', iS, Nsensors);
    hdf5str = ['/channel_groups/' num2str(iS-1) '/spikes/'];
    ST = h5read(kwik_file,[hdf5str 'time_samples']); % spike sample #s
    oC = h5read(kwik_file,[hdf5str 'clusters/main']); % cluster IDs
    WriteSingleSensorSpikesFromKlusta(ST, oC, data_fname, AT, dirOut, ...
        chanMap_fname, SSN, iS, sen_str);
end
fprintf(' done.\n');


end