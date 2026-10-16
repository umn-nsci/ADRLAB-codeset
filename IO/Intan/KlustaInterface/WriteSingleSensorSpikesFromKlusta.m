function [Ns, Nclu] = WriteSingleSensorSpikesFromKlusta(ST, oC, rawFname, AT, fpath, chanMap_fname, ssn, SN, sen_str, varargin)
% Write a .spikes file for a single tetrode from Klusta data, and a
% corresponding .clu file for that tetrode based on Klusta clusters.
%
% USAGE
%   WriteSingleSensorSpikesFromKlusta(ST, C, ...
%       fpathIn, fpath, chanMap_fname, ssn, SN, sen_str)
%
% INPUT
%   ST - spike times (in sample #s) (Nspikes-length vector)
%   oC - cluster IDs for each spike (Nspikes-length vector)
%   rawFname - filename of raw data file which was fed to Klusta
%   AT - aligned time (time of each sample, aligned from timestamps)
%   fpath - directory path for output .spikes and .clu files
%   chanMap_fname - filename of channel map
%   ssn - R###-YYYY-MM-DD string
%   SN - sensor/tetrode number for this sensor
%   sen_str - sensor string (e.g. 'TT' or 'Si')
%
% OUTPUT
%   Writes a .spikes file with the waveforms for each spike on a tetrode,
%   and a .clu file for each tetrode with the cluster IDs.
%   Files are named <ssn>-<sen_str><SN>.spikes and .clu
%
% Dec 2017
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities


%% Settings / Optional args
CMR = false;   % whether to perform common median referencing
locut = 600;  % lower freq for bandpass
hicut = 7500; % upper freq for bandpass
window = 32;  % window size
offset = 7;  % offset from beginning of window to spike time
ChunkSize = 1000000; % number of samples per chunk
FiltType = 'b'; %filter type: 'b' for butter, 'r' for RC
process_varargin(varargin);


%% Load and process raw data

% Load Intan -> TT/Si Probe channel map
eval(fileread(chanMap_fname));

% Get number of channels and samples in entire recording
Nc = numel(channel_map); %number of channels
sz = dir(rawFname);
Nts = sz.bytes/2/Nc; %total number of int16 samples in each raw file

% Open Klusta file to read
fid = fopen(rawFname, 'r'); 

% Load data from desired TTs from raw Klusta .dat file
Ncps = size(channel_map,2); %number of channels per sensor/TT
S = zeros(Ncps, Nts, 'int16'); %allocate array for this TT
SamplesRead = 0;
ts_inds = ((SN-1)*Ncps)+1:(SN*Ncps-1)+1; %inds in raw dat file for this sensor
while SamplesRead<Nts %while we haven't processed all samples in the file,
    
    % Read in this chunk
    Ntc = min(ChunkSize, Nts-SamplesRead); % Number samples for this chunk 
    Sr = fread(fid, [Nc Ntc], 'int16=>int16'); %read this chunk from file
    
    % Copy data for desired TT
    S(:, SamplesRead+1:SamplesRead+Ntc) = Sr(ts_inds, :);
    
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

% Transpose S (such that each column is data from 1 channel)
S = S';


%% Bandpass
if FiltType=='r' % RC filter
    
    % Check SpikeFilter is compiled
    if isempty(which('SpikeFilter'))
        [mexDir, ~, ~] = fileparts(which('SpikeFilter.c'));
        curDir = pwd;
        cd(mexDir);
        mex('SpikeFilter.c');
        cd(curDir);
    end
    
    % Filter
    Sf = int16(SpikeFilter(double(S), locut, hicut, fs));
    clear S;
    
elseif FiltType=='b' % Butterworth filter
    [Bb,Bc] = butter(6,[locut hicut]/(fs/2),'bandpass');
    Sf = double(S);
    clear S;
    for iC = 1:Ncps
        Sf(:,iC) = filtfilt(Bb, Bc, Sf(:,iC));
    end
    Sf = int16(Sf);
else
    error('Unknown Filter type')
end


%% Write .spikes file

% Don't use spikes which are w/i window of beginning or end
keep = ST>window & ST<(Nts-window);
ST = ST(keep);
oC = oC(keep);

%Extract spikes @ times from Kilosort
Ns = length(ST); %number of spikes
spikes = zeros(window, Ncps, Ns, 'int16');
for iS = 1:Ns %for each spike,
    spikes(:,:,iS) = Sf(ST(iS)-offset+1:ST(iS)-offset+window, :);
end

% Write the .spikes file
spikesFname = fullfile(fpath, [ssn sprintf('-%s%0.2d.spikes',sen_str,SN)]);
fid = fopen(spikesFname, 'w'); 
fwrite(fid, uint32(Ns), 'uint32');      % Number of spikes
fwrite(fid, uint16(Ncps), 'uint16');    % Number of channels
fwrite(fid, uint16(window), 'uint16');  % Length of spike waveform window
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
cluFname = fullfile(fpath, [ssn sprintf('-%s%0.2d.clu',sen_str,SN)]);
dlmwrite(cluFname, C, '%d');


end