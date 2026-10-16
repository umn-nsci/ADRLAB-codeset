function [Ns, Nclu] = WriteSingleTetSpikesFromKilosort(ST, oC, rawFname, AT, fpath, chanMap_fname, ssn, TTN, varargin)
% Write a .spikes file for a single tetrode from kilosort data, and a
% corresponding .clu file for that tetrode based on kilosort clusters.
% Before using this function you have to compile SpikeFilter! (see below)
%
% USAGE
%  WriteSingleTetSpikesFromKilosort(ST, oC, rawFname, AT, fpath, ...
%       chanMap_fname, ssn, TTN, 'OptArgName', OptArgValue)
%
% INPUT
%   ST - spike times (in sample #s) (Nspikes-length vector)
%   oC - cluster IDs for each spike (Nspikes-length vector)
%   rawFname - filename of raw data file which was fed to Kilosort
%   AT - aligned time (time of each sample, aligned from timestamps)
%   fpath - directory path for output .spikes and .clu files
%   chanMap_fname - filename of channel map
%   ssn - R###-YYYY-MM-DD string
%   TTN - tetrode number for this tetrode
%
% OPTIONAL INPUTS:
%   CMR - whether or not to use common median referencing (default = false)
%   ChunkSize - number of samples per chunk (default = 1000000)
%   FiltType - 'w' for wavelet filter, 'r' for RC, or 'b' for 
%       acausal butterworth, or 'f' for FIR (default = 'f')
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
%   Writes a .spikes file with the waveforms for each spike on a tetrode,
%   and a .clu file for each tetrode with the cluster IDs.
%
% NOTE
%   Before using this function with FiltType='r', you must 
%   compile SpikeFilter.c with:
%   
%   mex SpikeFilter.c
%
% ANOTHER NOTE:
%   This takes kind of a long time, and I'm not sure why...  ~400s for a
%   single TT.  It may be the common median referencing.
%
% July 2017
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

%% Settings / Optional args
CMR = false;   % whether to perform common median referencing
SpikeLowCut = 600;  % lower freq for bandpass
SpikeHighCut = 7500; % upper freq for bandpass
WindowSize = 32;  % window size
WindowOffset = 7;  % offset from beginning of window to spike time
ChunkSize = 1000000; % number of samples per chunk
FiltType = 'f';
process_varargin(varargin);

% FIR filter arguments
StopbandFrequency1 = max(0, SpikeLowCut-100);
StopbandFrequency2 = SpikeHighCut*1.5;
StopbandAttenuation1 = 120;
StopbandAttenuation2 = 120;
PassbandRipple = 1;
process_varargin(varargin);


%% Load and process raw data

% Load Intan -> TT/Si Probe channel map
[~, channel_map, shank, ~, fs, ~, ~, ~] = ...
    GetChannelMap_kilosort(chanMap_fname);

% Get number of channels and samples in entire recording
Nc = numel(channel_map); %number of channels
sz = dir(rawFname);
Nts = sz.bytes/2/Nc; %total number of int16 samples in each raw file

% Open Kilosort file to write
fid = fopen(rawFname, 'r'); 

% Load data from desired TTs from raw KiloSort .dat file
% and perform common median referencing
Ncps = size(channel_map,2); %number of channels per sensor/TT
S = zeros(Ncps, Nts, 'int16'); %allocate array for this TT
SamplesRead = 0;
while SamplesRead<Nts %while we haven't processed all samples in the file,
    
    % Read in this chunk
    Ntc = min(ChunkSize, Nts-SamplesRead); % Number samples for this chunk 
    Sr = fread(fid, [Nc Ntc], 'int16=>int16'); %read this chunk from file
    
    % Copy data for desired sensor
    S(:, SamplesRead+1:SamplesRead+Ntc) = ...
        Sr(find(shank==TTN), :); %#ok<FNDSB>
    
    % Subtract median
    if CMR
        S(:, SamplesRead+1:SamplesRead+Ntc) = ...
            S(:, SamplesRead+1:SamplesRead+Ntc) - median(Sr);
    end
        
    % Update how many samples we've read
    SamplesRead = SamplesRead + Ntc;
    
end

% Close raw file
fclose(fid);

% Transpose S (such that each column is data from 1 sensor)
S = S';


%% Bandpass
if FiltType=='r'
    S = int16(SpikeFilter(double(S), SpikeLowCut, SpikeHighCut, fs));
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
    for iC = 1:Ncps
        S(:,iC) = int16(d.filtfilt(double(S(:,iC))));
    end
elseif FiltType=='b'
    [Bb,Bc] = butter(6, [SpikeLowCut SpikeHighCut]/(SamplingRate/2), 'bandpass');
    for iC = 1:Ncps
        S(:,iC) = int16(filtfilt(Bb, Bc, double(S(:,iC))));
    end
else
    error('Unknown Filter type')
end


%% Write .spikes file

% Don't use spikes which are w/i window of beginning or end
keep = ST>WindowSize & ST<(Nts-WindowSize);
ST = ST(keep);
oC = oC(keep);

%Extract spikes @ times from Kilosort
Ns = length(ST); %number of spikes
spikes = zeros(WindowSize, Ncps, Ns, 'int16');
for iS = 1:Ns %for each spike,
    spikes(:,:,iS) = ...
        S(ST(iS)-WindowOffset+1:ST(iS)-WindowOffset+WindowSize, :);
end
clear S

% Write the .spikes file
spikesFname = fullfile(fpath, [ssn sprintf('-TT%0.2d.spikes',TTN)]);
fid = fopen(spikesFname, 'w'); 
fwrite(fid, uint32(Ns), 'uint32');      % Number of spikes
fwrite(fid, uint16(Ncps), 'uint16');    % Number of channels
fwrite(fid, uint16(WindowSize), 'uint16');  % Length of spike waveform window
fwrite(fid, AT(ST+1), 'double');        % Spike times
fwrite(fid, spikes, 'int16');           % Spike waveforms
fclose(fid);


%% Write .clu file

% Get unique cluster IDs for this TT
C = nan(size(oC));
uC = unique(oC); %unique cluster IDs
Nclu = length(uC); %number of clusters
for iC = 1:Nclu %for each unique cluster
    C(oC==uC(iC)) = iC; %give new monotonically increasing ID
end
C = [Nclu; C(:)]; %first line is number of classes found

% Write the .clu file
cluFname = fullfile(fpath, [ssn sprintf('-TT%0.2d.clu',TTN)]);
dlmwrite(cluFname, C, '%d');


end