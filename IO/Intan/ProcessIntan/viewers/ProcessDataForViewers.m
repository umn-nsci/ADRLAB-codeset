function [DATA_PROCESSED] = ProcessDataForViewers(DATA_RAW, varargin)
% Processes Intan tetrode data for the SWR and spike viewers.
%
% USAGE
%   SwrProcessAndView(DATA_RAW)
%     or
%   SwrProcessAndView(DATA_RAW, 'OptArgName', OptArgValue, ...)
%
% INPUT
%   DATA_RAW - Path to folder containing a session's raw data
%
% OPTIONAL INPUT
%   GetLfps - whether or not to extract LFPs (default = true)
%   GetSpikes - whether or not to extract spikes (default = false)
%   Denoise - whether or not to denoise before extracting spikes 
%       (default = true)
%   LfpChannel - which LFP channel to use for the LFP
%
% OUTPUT 
%   DATA_PROCESSED - path of directory where the processed data is stored
%
% Mar 2018
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities


%% Parse arguments
GetLfps = true;
GetSpikes = false;
Denoise = true;
LfpChannel = 1;
process_varargin(varargin);


%% Set up folders and filenames

% Get SSN and rat ID from directory name
inds = strfind(DATA_RAW, filesep);
raw_folder = DATA_RAW(inds(end)+1:end);
SSN = raw_folder(1:15);
rat = SSN(1:4);

% Create folder for processed data in same parent directory as raw data folder
DATA_PROCESSED = [DATA_RAW filesep '..' filesep raw_folder '-Processed'];
mkdir(DATA_PROCESSED)

% Assume channel map is in parent directory of raw data folder
chanMap = [DATA_RAW filesep '..' filesep rat '_channel_map_TT.txt'];


%% Process the Intan TT data (.spikes and .lfp)

% Sensor to use (TT or Si)
sensor = 'TT';

SETTINGS = {...
    'GetTime', false, ... whether or not to get aligned time from timestamps
    ... DENOISING
    'Denoise', Denoise, ... whether or not to denoise
    ... SPIKE EXTRACTION
    'GetSpikes', GetSpikes, ... whether or not to extract spikes
    'SpikeHighCut', 6000, ... freq at which to lowpass spikes
    'SpikeLowCut', 600, ... freq at which to highpass spikes
    'SpikeFilterType', 'b', ... Type of filter ('r' for RC, or 'b' for acausal butterworth, or 'w' for wavelet)
    'SpikeThreshStd', 5, ... noise std devs at which to detect spikes
    'SpikeManualThresh', 70, ... set to set threshold manually (in uV) (set to [] to use auto)
    'WindowSize', 32, ... number of samples to pull out for the spike waveform window
    'WindowOffset', 7, ... how many samples before threshold crossing to start window for spike extraction
    ... LFP EXTRACTION
    'GetLfps', GetLfps, ... whether or not to extract LFPs 
    'LfpFs', 2000, ... sampling frequency of LFP
    'LfpChannel', LfpChannel ... tetrode channel (or vector of channels for each TT) to use for the LFP (set to -1 to save LFP from ALL channels)
};

ProcessIntanData(DATA_RAW, DATA_PROCESSED, chanMap, sensor, SETTINGS);

end