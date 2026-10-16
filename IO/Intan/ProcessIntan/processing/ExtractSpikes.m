function ExtractSpikes(dirIn, dirOut, timeFile, chanMap, sensor, varargin)
% Writes spikes files from raw Intan data.
%
% USAGE
%   ExtractSpikes(dirIn, dirOut, timeFile, chanMap, sensor, ...
%       'OptionalInput', OptionalInputValue);
%
% INPUT
%   dirIn - directory path containing raw Intan .dat files
%   dirOut - directory path to write spikes and LFP files to
%   timeFile - filename of aligned time file
%   chanMap - filename of the channel map
%   sensor - sensor string (e.g. 'TT' or 'Si')
%
% OPTIONAL INPUTS:
%   SpikeFilterType - 'w' for wavelet filter, 'r' for RC, or 'b' for
%       acausal butterworth, or 'f' for FIR (default = 'b')
%   SpikeMaxScale - max wavelet scale to use for filter (default = 5)
%   SpikeMinScale - minimum wavelet scale to use for filter (default = 5)
%   SpikeHighCut - freq at which to lowpass spikes (default = 7000)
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
%   StopbandFrequency1 - stop band 1 frequency for FIR filter
%       (default = max(0, SpikeLowCut-100) )
%   StopbandFrequency2 - stop band 2 frequency for FIR filter
%       (default = SpikeHighCut*1.5)
%   StopbandAttenuation1 - stop band 1 attenuation for FIR filter
%       (default = 120)
%   StopbandAttenuation2 - stop band 2 attenuation for FIR filter
%       (default = 120)
%   PassbandRipple - pass band ripple for FIR filter (default = 1)
%   DesignMethod - filter design method (see Matlab documentation,
%       default='kaiserwin'
%
% OUTPUT
%   Writes .spikes files containing waveforms of detected spikes from raw
%       data in folderNameIn to folderNameOut.
%
% Mar 2017
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

% Adjusted 11/13/2020 for new channel map and naming conventions GWD

%% Parse optional inputs
SpikeHighCut = 7000;
SpikeLowCut = 600;
SpikeFilterType = 'b';
SpikeMaxScale = 5;
SpikeMinScale = 2;
SpikeThreshStd = 5;
SpikeManualThresh = [];
WindowSize = 32;
WindowOffset = 7;
Suffix = '_denoised';
process_varargin(varargin);

% FIR filter arguments
StopbandFrequency1 = max(0, SpikeLowCut-100);
StopbandFrequency2 = SpikeHighCut*1.5;
StopbandAttenuation1 = 12;
StopbandAttenuation2 = 12;
PassbandRipple = 1;
DesignMethod = 'kaiserwin';
process_varargin(varargin);


%% Get the channel map
[port, channel_map, tets, ~, SamplingRate, valids] = GetChannelMap(chanMap);
Nsens = max(tets(:)); %number of sensors/tetrodes


%% Create bandpass spike filter
if SpikeFilterType=='b' %butterworth acausal filter
    [Bb,Bc] = butter(8,[SpikeLowCut SpikeHighCut]/(SamplingRate/2),'bandpass');
elseif SpikeFilterType=='f' %FIR filter
    d = designfilt('bandpassfir', ...
        'StopbandFrequency1', StopbandFrequency1, ...
        'PassbandFrequency1', SpikeLowCut, ...
        'PassbandFrequency2', SpikeHighCut, ...
        'StopbandFrequency2', StopbandFrequency2, ...
        'StopbandAttenuation1', StopbandAttenuation1, ...
        'StopbandAttenuation2', StopbandAttenuation2, ...
        'PassbandRipple', PassbandRipple, ...
        'SampleRate', SamplingRate, ...
        'DesignMethod', DesignMethod);
end


%% Read time file
T = ReadTimeFile(timeFile);


%% Allocate array for all data from 1 sensor
ind = find(valids(:), 1); %first valid channel
fileNameIn = [dirIn filesep 'amp-' port(ind) ...
    sprintf('-%0.3d', channel_map(ind)) Suffix '.dat'];
sz = dir(fileNameIn);


%% Extract spikes for each sensor
SSN = SSNFromPath([dirIn filesep]);
fprintf('Extracting Spikes for %s...\n', SSN)
for iS = 1:Nsens %for each sensor,
    
    fprintf('  %s  %d / %d\n', sensor, iS, Nsens)
    
    sensorIdx = find(tets(:) == iS && valids(:));
    Nc = length(sensorIdx);
    if Nc == 0
        continue
    end
    
    S = zeros(sz.bytes/2, Nc); %Nsamples-by-Nchannels array for single sensor
    threshs = zeros(Nc,1);
    
    % Load this sensor's data
    for iC = 1:Nc
        fileNameIn = [dirIn filesep 'amp-' port(sensorIdx(iC)) ...
            sprintf('-%0.3d', channel_map(sensorIdx(iC))) Suffix '.dat'];
        S(:,iC) = -LoadIntanRaw(fileNameIn); %load this sensor's data
    end
    
    % Spike filter
    if SpikeFilterType=='b' %butterworth acausal filter
        for iC = 1:Nc
            S(:,iC) = filtfilt(Bb, Bc, S(:,iC));
        end
    elseif SpikeFilterType=='f' %FIR filter
        for iC = 1:Nc
            S(:,iC) = d.filtfilt(S(:,iC));
        end
    elseif SpikeFilterType=='r' %RC filter
        Sf = SpikeFilter(S, SpikeLowCut, SpikeHighCut, SamplingRate);
        S = Sf;
    elseif SpikeFilterType=='w' % Wavelet filter
        Sf = SpikeFilter(S, SpikeMinScale, SpikeMaxScale, -1);
        S = Sf;
    else
        error('Unknown filter type');
    end
    
    % Get spike threshold for each channel
    if ~isempty(SpikeManualThresh) %manually
        if isscalar(SpikeManualThresh) %scalar threshold
            threshs(:) = SpikeManualThresh;
        elseif length(SpikeManualThresh)==Nc %thresholds for each channel
            threshs = SpikeManualThresh;
        elseif iscell(SpikeManualThresh) %thresholds for each sensor
            if isscalar(SpikeManualThresh{iS}) %scalar threshold
                threshs(:) = SpikeManualThresh{iS};
            elseif length(SpikeManualThresh{iS})==Nc %per-channel
                threshs = SpikeManualThresh{iS};
            else
                error('Unknown SpikeManualThresh setting');
            end
        else
            error('Unknown SpikeManualThresh setting');
        end
    else
        for iC = 1:Nc % auto-calculate threshold
            threshs(iC) = SpikeThreshStd*median(abs(S(:,iC)))/0.6745;
        end
    end
    
    % Detect spiketimes, extract waveforms, interpolate/align to max,
    % And save to spikes file using a mex file
    % NOTE: first have to compile with 'mex SaveSpikes.c'
    fileNameOut = [dirOut filesep SSN ...
        sprintf('-%s%0.2d.spikes', sensor, tets(sensorIdx(1)))];
    SaveSpikes(fileNameOut, S, T, threshs, WindowSize, WindowOffset);
    
end

