function ExtractLfps(dirIn, dirOut, timeFile, chanMap, sensor, varargin)
% Writes LFP files from raw Intan data.
%
% USAGE
%   ExtractLfps(dirIn, dirOut, timeFile, ...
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
%   LfpFs - sampling frequency of LFP (in Hz, default = 2000)
%   LfpChannel - tetrode channel (or vector of channels for each sensor) 
%       to use for the LFP. Set to -1 to save LFP from ALL the channels.
%
% OUTPUT
%   Writes .lfp files with decimated lowpassed lfps.
%
% Mar 2017
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

% Adjusted Aug 2022 for new naming conventions GWD


%% Parse optional inputs
LfpFs = 2000;
LfpChannel = 1;
process_varargin(varargin);


%% Get the channel map
[port, channel_map, sens, ~, SamplingRate, valids, sensorChan, ~, ~, probeLetter] = GetChannelMap(chanMap);


%% Calculate decimation factor
DF = SamplingRate/LfpFs;

    
%% Get LFP for ALL channels
if LfpChannel==-1
    fprintf('Extracting LFPs for ALL channels...\n');
    
    LfpChannel = channel_map;    
    nChan = numel(LfpChannel);
else
    if ~any(ismember(LfpChannel,channel_map))
        error('One of your requested LFP channels does not exist in your channel map')
    end
end


%% Get LFPs from each sensor
try
    SSN = SSNFromPath([dirIn filesep]);
catch ME
    warning(['SSNFromPath requires a version of matlab >2015.  Defaulting to 15-digit SSN. (' ME.identifier ')'])
    inds = strfind(dirIn, filesep);
    SSN = dirIn(inds(end)+1:end);
    SSN = SSN(1:15);
end

writeTimeData = 0;
fprintf('Extracting LFPs for %s',SSN)
for t = 1:nChan %for each channel,

    fprintf('\b\b\b\b\b\b\b\b\b\b\b%0.2d / %0.2d ...', t, nChan)

    % Find where in the map this channel is
    channMapIdx = channel_map == LfpChannel(t);
    
    % If the channel is valid
    if valids(channMapIdx)
        
        % Load the data
        fileNameIn = [dirIn filesep 'amp-' port(channMapIdx) ...
            sprintf('-%0.3d.dat', channel_map(channMapIdx))];
        S = LoadIntanRaw(fileNameIn);

        % Decimate
        S = decimate(S, DF, 'fir');

        % Save to file
        fileNameOut = [dirOut filesep SSN ...
            sprintf('-%s%s%d_%0.2d.lfp', sensor, probeLetter(channMapIdx), sens(channMapIdx), sensorChan(channMapIdx))];
        WriteIntanLfp(fileNameOut, S);
        
        writeTimeData = 1;
    end

end


%% Generate LFP time file

% If there were any valid channels (presumibly so) write the time file)
if writeTimeData
    % Read time file
    T = ReadTimeFile(timeFile);
    
    % Find times of LFP samples
    xl = linspace(1, length(T), length(S)); %noninteger indexes to sample time
    Tl = interp1(1:length(T), T, xl); %interpolate samples
    
    % Write LFP time aligned
    fileNameOut = [dirOut filesep SSN '-LfpTime.dat'];
    fid = fopen(fileNameOut, 'w');
    fwrite(fid, Tl, 'double');
    fclose(fid);
end

fprintf('  done.\n')

end
