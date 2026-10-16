function WriteSingleSensorWaveformsFromKilosort_raw(ST, oC, cID, cNum, cTyp, channelFiles, fpath, chanMap_fname, ssn, SensNum, sensorName, sensLetter, varargin)


% Write a .mat file contining WF information for each cluster extracted and
% saved from Kilosort data. WF data comes only from the sensor from which
% the unit was recorded and contains WF data from every channel on that
% sensor. Both avg WF (mean) and the std of the WF are included in the
% output file.
%
% USAGE
%   WriteSingleSensorWaveformsFromKilosort_raw(ST, oC, rawFname, AT, fpath,...
%       chanMap_fname, ssn, TTN, sensorName, 'OptArgName', OptArgValue)
%
% INPUT
%   ST - spike times (in sample #s) (Nspikes-length vector)
%   oC - cluster IDs for each spike (Nspikes-length vector)
%   cID - clusterID of each included cluster (From Kilo)
%   cNum - clusterNumber for naming purposes (Iterative count)
%   cTyp - cluster type, Good or MUA for file naming
%   channelFiles - filename of raw data file which was fed to Kilosort
%   fpath - directory path for output file
%   chanMap_fname - filename of channel map
%   ssn - R###-YYYY-MM-DD string
%   SensNum - Sensor number that we are working on corresponding to entry
%   in channel map
%   sensorName - sensor identifier (e.g. 'TT' or 'Si')
%
% OPTIONAL INPUTS:
%   FiltType - 'n' for none, 'w' for wavelet filter, 'r' for RC, 'b' for
%       acausal butterworth,  'f' for FIR (default = 'b')
%   WindowSize - number of samples to pull out for the spike waveform
%       window (default = 32)
%   WindowOffset - how many samples before threshold crossing to start
%       window for spike extraction (default = 7)
%   SpikeLowCut - freq at which to highpass spikes (default = 600)
%   SpikeHighCut - freq at which to lowpass spikes (default = 6000)
%   StopbandFrequency1 - stop band 1 frequency for FIR filter
%       (default = max(0, SpikeLowCut-100) )
%   StopbandFrequency2 - stop band 2 frequency for FIR filter
%       (default = SpikeHighCut*1.5)
%   StopbandAttenuation1 - stop band 1 attenuation for FIR filter
%       (default = 120)
%   StopbandAttenuation2 - stop band 2 attenuation for FIR filter
%       (default = 120)
%   PassbandRipple - pass band ripple for FIR filter (default = 1)
%
% OUTPUT
%   Writes a .mat file for each cluster with the avg & std waveform on each sensor channel
%
% Jan 2020 GWDiehl

% David Redish Lab, University of Minnesota Twin Cities

%% Settings
SpikeLowCut = 600;  % lower freq for bandpass
SpikeHighCut = 6000; % upper freq for bandpass
WindowSize = 32;  % window size
WindowOffset = 7;  % offset from beginning of window to spike time
FiltType = 'b';

process_varargin(varargin);

% FIR filter arguments
StopbandFrequency1 = max(0, SpikeLowCut-100);
StopbandFrequency2 = SpikeHighCut*1.5;
StopbandAttenuation1 = 120;
StopbandAttenuation2 = 120;
PassbandRipple = 1;
process_varargin(varargin);



%%
[~, ~, sensor, ~, fs, ~, ~, connected,sensorChan,probeLetter] = ...
    GetChannelMap_kilosort(chanMap_fname);

sensor_t = sensor';
sensorChan_t = sensorChan';
probeLetter_t = probeLetter';
% Removed June 2022 GWD
% % % ChanToUse = find(sensor_t==SensNum); %Which channels within the mapping are on the sensor of interest

ChanToUse = 1:numel(sensor_t); % Use all channels, Include WFs from everything included within a given channel map June 2022 GWD
nChan = numel(ChanToUse);

% Exclude a buffer of 5x the period of the low cut filer to avoid filter artifactrs
bufferWindow = 1/SpikeLowCut*fs*5; 

% Don't use spikes which are w/i window of beginning or end of samples

% Load first channel but if that isn't connected then find the first one
% that is connected April 2022 UM
indx = 1;
while isempty(channelFiles{indx})
    indx = indx+1;
end

S = LoadIntanRaw(channelFiles{indx});
keep = ST>bufferWindow & ST<(length(S)-bufferWindow);
ST = ST(keep);
oC = oC(keep);


%% Allocate WF data

nCells = length(cNum);

WF_Avg = nan(WindowSize,nChan,nCells); % TimeSamples x SensorChannels x Cells 
WF_Var = nan(WindowSize,nChan,nCells);

% Identify the appropriate names for each channel
WFChanNames = arrayfun(@(x)  sprintf('%s%s%d_%0.2d', sensorName, probeLetter_t(x), sensor_t(x), sensorChan_t(x)),ChanToUse,'uniformoutput',0);
% % % % Sort the channels such that they run in sequence
% % % [sortedChanNames, sortingOrder] = sort(WFChanNames);


%% Cycle through the individual channel data

for ch = 1:nChan
    fprintf('Writing WFs for channel %d/%d...\n', ch, nChan);
    
    mapIdx = ChanToUse(ch);
    
    % If it was not connected it was not included in the Kilosort base file
    if ~connected(mapIdx) 
        continue
    end
    
    % Load the channel
    tempFileName = channelFiles{mapIdx};
    S = LoadIntanRaw(tempFileName);
    
    % Bandpass
    if FiltType=='r'
        S = SpikeFilter(S, SpikeLowCut, SpikeHighCut, fs);
    elseif FiltType=='f' %FIR filter
        d = designfilt('bandpassfir', ...
            'StopbandFrequency1', StopbandFrequency1, ...
            'PassbandFrequency1', SpikeLowCut, ...
            'PassbandFrequency2', SpikeHighCut, ...
            'StopbandFrequency2', StopbandFrequency2, ...
            'StopbandAttenuation1', StopbandAttenuation1, ...
            'StopbandAttenuation2', StopbandAttenuation2, ...
            'PassbandRipple', PassbandRipple, ...
            'SampleRate', fs);        
        S = d.filtfilt(S);
        
    elseif FiltType=='b'
        [Bb,Bc] = butter(8, [SpikeLowCut SpikeHighCut]/(fs/2), 'bandpass');        
        S = filtfilt(Bb, Bc, S);
        
    elseif FiltType=='n'
        % then do nothing!
    else
        error('Unknown Filter type')
    end
    
    % Extract out the WF of each cell and compute Mean/Var
    for cl = 1:nCells
        ST_C = ST(oC == cID(cl));
        temp = arrayfun(@(x) S(x-WindowOffset+1:x-WindowOffset+WindowSize),ST_C,'uniformoutput',0);
        cellWF = horzcat(temp{:});
        WF_Avg(:,ch,cl) = nanmean(cellWF,2);
        WF_Var(:,ch,cl) = nanvar(cellWF,0,2);        
    end
    
    
end

%% Save files

WFData = struct;
WFData.ChanName = WFChanNames;
% % % WFData.ChanName = sortedChanNames;
for cl = 1:nCells 
    
    WFData.Mean = WF_Avg(:,:,cl);
    WFData.Std = sqrt(WF_Var(:,:,cl));
% %     WFData.Mean = WF_Avg(:,sortingOrder,cl);
% %     WFData.Std = sqrt(WF_Var(:,sortingOrder,cl));
    
    if cTyp(cl) == 2 % Good Cluster
        fname_WF = sprintf('%s\\%s-%s%s%d_%0.2dt_WF', fpath, ssn, ...
            sensorName, sensLetter(cl), SensNum(cl), cNum(cl)); % Template WF filename
    elseif cTyp(cl) == 1 %MUA
        fname_WF = sprintf('%s\\%s-%s%s%d_%0.2d_t_WF', fpath, ssn, ...
            sensorName, sensLetter(cl), SensNum(cl), cNum(cl)); % Template WF filename
    end    
    
    save(fname_WF,'-struct','WFData')
end
