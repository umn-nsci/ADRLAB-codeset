function ProcessIntanData(dirIn, dirOut, chanMap, sensor, varargin)
% Writes spikes and LFP files from raw Intan data.
%
% USAGE
%   PromoteIntanDataTetrode(dirIn, dirOut, chanMap, SETTINGS);
%
% INPUT
%   dirIn - directory path containing raw Intan .dat files
%   dirOut - directory path to write spikes and LFP files to
%   chanMap - filename of the channel map
%   sensor - sensor string ('TT' or 'Si' or 'Ref')
%
% OPTIONAL INPUTS:
%
%  Either pass name-value pairs as additional arguments, or a single
%  additional argument which is a cell array of name-value pairs:
%
%  GetTime - whether to get aligned time from timestamps (default = true)
%
%  DENOISING
%   Denoise - whether or not to denoise (default = true)
%   SampleMin - offset in sec from beginning of recording to start the
%       sample taken for PCA calculation (in s, default = 1800)
%   SampleMax - offset in sec from beginning of recording to END the
%       sample taken for PCA calculation (in s, default = 2400)
%   SampleDF - Decimation factor for sample: take every SampleDF points
%       between SampleMin and SampleMax for PCA (default = 5)
%   NumPc - number of principal components to remove for mechanical noise
%       (default = 5)
%   ChunkSize - default size of each chunk in # of samples
%   Suffix - the suffix to use for the denoised files 
%       (default =  '_denoised')
%
%  SPIKE EXTRACTION
%   GetSpikes - whether or not to extract spikes (default = true)
%   SpikeFilterType - 'w' for wavelet filter, 'r' for RC, or 'b' for 
%       acausal butterworth, or 'f' for FIR (default = 'f')
%   SpikeMaxScale - max wavelet scale to use for filter (default = 6)
%   SpikeMinScale - minimum wavelet scale to use for filter (default = 3)
%   SpikeHighCut - freq at which to lowpass spikes (default = 6000)
%   SpikeLowCut - freq at which to highpass spikes (default = 600)
%   SpikeThreshStd - noise std devs at which to detect spikes (default = 5)
%   SpikeManualThresh - manual threshold in uV (default = [])
%       To use automatic thresholding, set = []
%       To use same value for every channel, set to a scalar value.
%       To use a different value for each channel, set to a vector where
%           i-th element of the vector is threshold for the i-th channel.
%       To use different settings for each sensor, pass a cell array with
%           one element per sensor, each element either [], a scalar, or
%           a per-channel vector.
%   WindowSize - number of samples to pull out for the spike waveform
%       window (default = 32)
%   WindowOffset - how many samples before threshold crossing to start
%       window for spike extraction (default = 7)
%
%  LFP EXTRACTION
%   GetLfps - whether or not to extract LFPs (default = true)
%   LfpFs - sampling frequency of LFP (in Hz, default = 2000)
%   LfpChannel - tetrode channel (or vector of channels for each TT) to use
%       for the LFP. Set to -1 to save LFP from ALL the channels
%
% OUTPUT
%   Writes .spikes file containing spike waveforms, and .lfp files with
%   decimated lowpassed lfps.
%
% NOTES
%   Before using this function you must first compile SaveSpikes and 
%       SpikeFilter with:
%
%       mex SaveSpikes.c
%       mex SpikeFilter.c
%
% Mar 2017, updated Nov 2017
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities


%% Parse optional inputs

% Time alignment
GetTime = true;

% Denoising
Denoise = false;
SampleMin = 1800;
SampleMax = 2400;
SampleDF = 5;
ChunkSize = 100*20000;
NumPc = 5;
Suffix = '_denoised';

% Spike extraction
GetSpikes = true;
SpikeHighCut = 6000;
SpikeLowCut = 600;
SpikeFilterType = 'f';
SpikeMaxScale = 4;
SpikeMinScale = 1;
SpikeThreshStd = 5;
SpikeManualThresh = [];
WindowSize = 32;
WindowOffset = 7;

% LFP extraction
GetLfps = true;
LfpFs = 2000;
LfpChannel = 1;

% File Format
SingleFileFormat = false;

%UM custom clock and data name
clkExtension = 'board-DIN-00.dat';
dataExtension = 'board-DIN-01.dat';

% Parse arguments
if ~isempty(varargin)
    if length(varargin)==1 % 1 arg: cell array list of name-value pairs
        varargin = process_varargin(varargin{:});
    else % additional args: list of name-value pairs
        varargin = process_varargin(varargin);
    end
end

if ~Denoise
    Suffix = '';
end


%% Check directories exist
if ~exist(dirIn, 'dir')
    error('Input folder does not exist')
end
if ~exist(dirOut, 'dir')
    mkdir(dirOut);
end


%% Compile SaveSpikes and SpikeFilter if needed
if isempty(which('SaveSpikes')) && GetSpikes
    [mexDir, ~, ~] = fileparts(which('SaveSpikes.c'));
    curDir = pwd;
    cd(mexDir);
    mex('SaveSpikes.c');
    cd(curDir);
end
if isempty(which('SpikeFilter')) && (SpikeFilterType=='r' || SpikeFilterType=='w')
    [mexDir, ~, ~] = fileparts(which('SpikeFilter.c'));
    curDir = pwd;
    cd(mexDir);
    mex('SpikeFilter.c');
    cd(curDir);
end


%% Synchronize Intan and Matlab time
clkFname = [dirIn filesep clkExtension];
dataFname = [dirIn filesep dataExtension];
TSname = [dirIn filesep 'time-aligned.dat'];
fprintf('\nAligning Intan and Matlab time... ');
WriteSyncedNeuralTimesFile(clkFname, dataFname, TSname, GetTime);
fprintf('done.\n');


%% Extract LFPs
if GetLfps
    if SingleFileFormat
         ExtractLfps_SingleFileFormat(dirIn, dirOut, TSname, chanMap, sensor, ...
            'LfpFs', LfpFs, 'LfpChannel', LfpChannel);
    else
        ExtractLfps(dirIn, dirOut, TSname, chanMap, sensor, ...
            'LfpFs', LfpFs, 'LfpChannel', LfpChannel);
    end
end

 
%% Denoise the raw signal before spike extraction
if Denoise && GetSpikes
    PcaArtifactRemoval(dirIn, chanMap, 'SampleMin', SampleMin, ...
        'SampleMax', SampleMax, 'SampleDF', SampleDF, ...
        'ChunkSize', ChunkSize, 'NumPc', NumPc, 'Suffix', Suffix);
end


%% Extract spikes
if GetSpikes
    ExtractSpikes(dirIn, dirOut, TSname, chanMap, sensor, ...
        'SpikeHighCut', SpikeHighCut, 'SpikeLowCut', SpikeLowCut, ...
        'SpikeThreshStd', SpikeThreshStd, ...
        'SpikeManualThresh', SpikeManualThresh, ...
        'WindowSize', WindowSize, 'WindowOffset', WindowOffset, ...
        'SpikeFilterType', SpikeFilterType, ...
        'SpikeMinScale', SpikeMinScale, ...
        'SpikeMaxScale', SpikeMaxScale, 'Suffix', Suffix);
end


end
