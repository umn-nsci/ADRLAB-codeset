function RunKiloSort(fpathIn, fpath, data_fname, chanMap_fname, config_fname, varargin)
% Run Kilosort on raw intan data.  Works for both tetrodes and Silicon
% probes as long as you use the correct channel map file.
%
% USAGE
%   RunKiloSort(fpathIn, fpath, data_fname, chanMap_fname, ...
%       config_fname, 'OptArgName', OptArgValue);
%
% INPUT
%   fpathIn - directory path containing raw Intan files
%   fpath - directory to generate output kilosort data into
%   data_fname - filename for the single Kilosort-format binary data
%   chanMap_fname - filename of channel map
%   config_fname - filename for the Kilosort configuration file
%
% OPTIONAL INPUT
%   System - either 'Intan' or 'Neuralynx' (default = 'Intan')
%   WriteKilosortFormat - whether or not to write the kilosort formatted
%       file (default=true)
%   Nclusters - max number of clusters to use for kilosort (default=64)
%   AddSsn - whether to prepend SSN to raw filenames
%   KilosortThresh - kilosort spike threshold in standard deviations
%
% OUTPUT
%   Runs kilosort which generates the rez.mat file and python files which
%   can be read by phy.
%
% EXAMPLE
%   RunKiloSort('C:\Data\R422\R422-2017-05-18', ...
%       'R422-2017-05-18-KilosortRaw-TTs', ...
%       'F:\Data\Processed\R444\R444_channel_map_24TT.txt', ...
%       'C:\...\KiloSort\config_KiloSort_24TT.m');
%
% June 2017
% Brendan Hasz
% haszx010@umn.edu

% Sept 2022 
% UM added ability to choose custom parameters based on region also to
% recalculate the binary file if desired otherwise everything else is
% recalculated
% David Redish Lab, University of Minnesota Twin Cities

% Optional arguments
System = 'Intan';
WriteKilosortFormat = true;
SingleFileFormat = false;
Nclusters = nan; 
AddSsn = true; 
KilosortThresh = -5;
ConvertNlxToVoltage = false;
%UM Changes
Target = '';
Recalculate = false;
nTemplates = nan;
process_varargin(varargin);

% Check if data_fname is full path
if ~contains(data_fname, '\') %not full path
    data_fname = fullfile(fpath, data_fname);
end

% Check if there is existing Kilosort data in the output folder
KO = cell(5,1); %cell array of Kilosort Output files
KO{1} = fullfile(fpath, 'spike_times.npy');
KO{2} = fullfile(fpath, 'spike_clusters.npy');
KO{3} = fullfile(fpath, 'cluster_groups.csv');
KO{4} = fullfile(fpath, 'spike_templates.npy');
KO{5} = fullfile(fpath, 'templates.npy');
KO{6} = data_fname; %Kilosort formated Voltage Data

%UM Changes so that you don't have to delete binary everytim or press
%enter. Instead delete the KS files.
fclose('all');
dataBinaryFile = dir(data_fname);
if ~Recalculate
    WriteKilosortFormat = DeleteKSFilesKeepBinary(dataBinaryFile);
else
    %re run everything from scratch to avoid weird overwrites
    warning('Deleting main kilsort folder %s', dataBinaryFile.folder);
    delete(dataBinaryFile.folder);
    WriteKilosortFormat = true;
end
%ORIGINAL CODE HERE FOR IF THINGS BREAK
% for iF = 1:length(KO)
%     if exist(KO{iF}, 'file')
%         warning([KO{iF} ' already exists. Press any key to continue and delete, Ctrl-C to abort.'])
%         pause;
%         delete(KO{iF});
%     end
% end

% Check Kilosort and npy-matlab folders are in path
if isempty(which('fitTemplates'))
    error('Add Kilosort-master folder and subfolders to your path!')
end
if isempty(which('readNPY'))
    error('Add npy-matlab-master folder and subfolders to your path!')
end

% Convert raw data to Kilosort format
if WriteKilosortFormat
    if SingleFileFormat
        ConvertRawToKiloSort_SingleFileFormat(fpathIn, data_fname, chanMap_fname);
    else
        if strcmp(System, 'Neuralynx') %neuralynx raw files
            if ConvertNlxToVoltage
                ConvertRawToKiloSort_neuralynx_Voltaged(fpathIn, data_fname, ...
                    chanMap_fname, 'AddSsn', AddSsn);
            else
                ConvertRawToKiloSort_neuralynx(fpathIn, data_fname, ...
                    chanMap_fname, 'AddSsn', AddSsn);
            end
        else %intan raw files
            ConvertRawToKiloSort(fpathIn, data_fname, chanMap_fname);
        end
    end
end

% Run the configuration file, it builds the structure of options (ops)
run(config_fname)

% Get custom tar get settings
if ~isempty(Target)
    targetConfigName = sprintf('config_KiloSort_Si_%s.m', Target);
    if exist(targetConfigName, 'file')
        targetConfigName = fullfile(dir(config_fname).folder, targetConfigName);
        fprintf('Loading custom config file %s\n', targetConfigName);
        run(targetConfigName);
    else
        fprintf('Could not find the config file for %s (%s) using default parameters\n',...
            Target, targetConfigName);
    end
end

ops.fbinary = data_fname;   %set the data filename
%ops.Nfilt = Nclusters;      %number of clusters
%ops.spkTh = KilosortThresh; %overall threshold for detecting spikes for template creating etc (std) 
    %e.g x std from filtered, referenced mean to create templates and the whitening matrix
ops.ForceMaxRAMforDat = 15000000000;
%ops.maskMaxChannels = 8; %how many channels to mask up and down, 8 for a P-probe gets you the entire shank if the waveform is in the middle

if ~isnan(nTemplates)
    ops.Nfilt = ops.Nchan*nTemplates - mod(ops.Nchan*nTemplates, 32);
end

if ~isnan(Nclusters)
    ops.Nfilt = Nclusters;
end

% Make channel map for Kilosort
chanMapOut = fullfile(fpath, 'chanMap.mat');
WriteKiloSortChannelMap(chanMap_fname, chanMapOut);

% Run KiloSort
[rez, DATA, uproj] = preprocessData(ops); % preprocess data and extract spikes for initialization
rez                = fitTemplates(rez, DATA, uproj);  % fit templates iteratively
rez                = fullMPMU(rez, DATA);% extract final spike times (overlapping extraction)

% Save python results file for Phy
rezToPhy_Kilosort(rez, fpath);
save(fullfile(fpath,  'rez.mat'), 'rez');

end
