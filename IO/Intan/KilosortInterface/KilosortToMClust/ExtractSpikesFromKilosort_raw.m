function ExtractSpikesFromKilosort_raw(rawFname, timePath, fpathIn, fpath, chanMapFname, sensorName, varargin)
% Write .spikes files (containing waveforms and spike times) and .clu files
% (containing cluster IDs for each spike) for all tetrodes or probes,
% straight from kilosort templates and raw data.  *Don't* need to phy the
% data before running this script.
%
% USAGE
%   ExtractSpikesFromKilosort_raw(rawFname, timePath, ...
%                                 fpathIn, fpath, chanMapFname, ...
%                                 'OptArgName', OptArgValue)
%
% INPUT
%   rawFname - filename of raw data file which was fed to Kilosort
%   timePath - path containing timestamps (board-DIN-00.dat etc)
%   fpathIn - directory containing the KiloSort output .npy files
%   fpath - directory path for output .spikes and .clu files
%   chanMapFname - filename of channel map
%   sensorName - sensor identifier (e.g. 'TT' or 'Si')
%
% OPTIONAL INPUT
%   GetTime - whether or not to align time using timestamps (default=true)
%   System - what system ('Intan' or 'Neuralynx')
%   CMR - whether to perform common median referencing (default=false)
%
% OUTPUT
%   Writes .spikes and .clu files for each tetrode.
%
% EXAMPLE
%   ExtractSpikesFromKilosort_raw(...
%       'F:\Data\Raw\R422\R422-2017-05-18\R422-2017-05-18-KilosortRaw-24TT.dat', ...
%       'F:\Data\Raw\R422\R422-2017-05-18', ...
%       'F:\Data\Processed\R422\R422-2017-05-18\Kilosort-24TT', ...
%       'F:\Data\Processed\R422\R422-2017-05-18', ...
%       'C:\Users\hasz\Documents\MATLAB\KiloSort\channel_map_24TT.txt');
%
% Sep 2017
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities


%% Optional arguments
GetTime = true;
System = 'Intan';
CMR = false;   % whether to perform common median referencing
process_varargin(varargin);


%% Check npy-matlab folders are in path
if isempty(which('readNPY'))
    error('Add npy-matlab-master folder and subfolders to your path!')
end


%% Filenames

% .npy files
spike_time_fname = fullfile(fpathIn, 'spike_times.npy');
spike_clusters_fname = fullfile(fpathIn, 'spike_clusters.npy');
cluster_groups_fname = fullfile(fpathIn, 'cluster_groups.csv');
spike_templates_fname = fullfile(fpathIn, 'spike_templates.npy');
spike_template_dat_fname = fullfile(fpathIn, 'templates.npy');

% SSN
ssn = SSNFromPath([fpath filesep]);

%% Load Intan -> TT/Si Probe channel map
[port, channel_map, shank, ~, fs, ~, ~, connected] = ...
    GetChannelMap_kilosort(chanMapFname);

%% Load spike times
ST = readNPY(spike_time_fname);

%% Find what TT (/sensor) each spike is on from templates

% Load templates for each spike
Temps = readNPY(spike_templates_fname);

% Find what TT each template is on from spike templates
TTids = shank(connected); % TT # of each channel
TP = readNPY(spike_template_dat_fname); %spike templates (Ntemplates-by-Nsamples-by-Nchannels matrix)
tempTT = nan(size(TP,1),1); %what TT each template is on
for iT = 1:size(TP,1) %for each spike template,
    enC = squeeze(sum(power(TP(iT,:,:),2),2)); %energy of this template on each channel
    [~,mind] = max(enC); %channel w/ max energy
    tempTT(iT) = TTids(mind); %tetrode ID for this template
end

% Find what TT each spike was on
TTs = Temps;
uTemps = unique(Temps); %unique template IDs
for iT = 1:length(uTemps)
    TTs(Temps==uTemps(iT)) = tempTT(uTemps(iT)+1);
end


%% Get Synchronized time

% Intan system, use aligned time
if strcmp(System, 'Intan')
    % Get aligned time vector from timestamps
    clkFname = [timePath filesep 'board-DIN-00.dat'];
    dataFname = [timePath filesep 'board-DIN-01.dat'];
    if GetTime && exist(clkFname, 'file')==2 && exist(dataFname, 'file')==2 %timestamps?
        T = GenerateSyncedNeuralTimes(clkFname, dataFname); % get time from em
    else %otherwise just use default Intan time
        warning('NO TIMESTAMPS FOUND. Using default intan time. YOU WILL NOT BE ABLE TO SYNC TRACKING AND NEURAL DATA!  Hit any key to continue if this is OK.');
        pause;
        Tname = [timePath filesep 'time.dat']; %filename for time
        fid = fopen(Tname, 'rb');
        sz = dir(Tname);
        T = fread(fid, sz.bytes/4, 'int32');
        fclose(fid); %close the file
        T = double(T)/fs;
    end
    
% Neuralynx, use time from file
elseif strcmp(System, 'Neuralynx')
    fname = [timePath filesep ssn '-P' sprintf('%0.2d',channel_map(1)) '.ncs'];
    [CSCout,~,~] = LoadCSC(fname);
    T = CSCout.T;
    
% Unknown system
else
    error(['Unsupported System: ' System])
end


%% Write a .spikes and .clu file for each TT

tets = unique(shank);
t1 = tic;
totu = 0;
for iT = 1:length(tets)
    fprintf('Sensor %d / %d ...\n', iT, length(tets));
    t2 = tic;
    tinds = TTs==tets(iT);
    if nnz(tinds)>0
        tT = ST(tinds); %spike times for spikes on this sensor
        tC = Temps(tinds);  %cluster IDs for spikes on this TT
        [Ns, Nclu] = ...
            WriteSingleSensorSpikesFromKilosort_raw(tT, tC, ... write 
                rawFname, T, fpath, chanMapFname, ssn, ...      spikes
                tets(iT), sensorName, 'CMR', CMR); %            to file
        fprintf('  Extracted %d spikes\n  %d putative units\n', Ns, Nclu);
        disp(['  Elapsed time: ' num2str(toc(t2)) ' seconds.']);
        totu = totu + Nclu; %count total number of units
    else
        fprintf('  No spikes detected on Sensor %d\n', iT);
    end
end
disp(['Total elapsed time: ' num2str(toc(t1)) ' seconds.']);
disp(['Total putative units: ' num2str(totu)]);

end
