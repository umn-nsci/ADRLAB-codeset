function ExtractLfps_SingleFileFormat(dirIn, dirOut, timeFile, chanMap, sensor, varargin)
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
% Aug 2019 by GWDiehl adapted from ExtractLfps written by BHasz
% David Redish Lab, University of Minnesota Twin Cities

% Adjusted Aug 2022 for new naming conventions GWD


%% Parse optional inputs
LfpFs = 2000;
LfpChannel = 1;
ChunkSize = 1000000; %number of samples per chunk
process_varargin(varargin);


%% Get the channel map
[~, channel_map, sens, ~, SamplingRate, valids, sensorChan, ~, ~, probeLetter] = GetChannelMap(chanMap);
channel_map = channel_map+1; % Intan starts at 0;
[OriginalChannelList,OriginalChannelsActive] = extractOrigCountsFromChannelMap(chanMap);
TotalChannels = numel(OriginalChannelList(OriginalChannelsActive));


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

origFile = [dirIn filesep 'amplifier.dat'];
sz = dir(origFile);
totalSamples = sz.bytes/2/TotalChannels;

fn_temp = cell(nChan, 1);  %cell array of file names
fid_temp = cell(nChan, 1);  %cell array of file pointers

for iC = 1:nChan % for each channel create temp files 
    fn_temp{iC} = [dirOut filesep 'temp' ...
        sprintf('-%0.3d.dat', iC)];
    fid_temp{iC} = fopen(fn_temp{iC}, 'wb'); %create a new file
    fclose(fid_temp{iC}); %close it
    fid_temp{iC} = fopen(fn_temp{iC}, 'ab'); %reopen the file to append to it
end


% Write Intan .dat files to seperate files for each LFP channel
S = zeros(TotalChannels, ChunkSize, 'int16'); %array to store chunks
SamplesRead = 0;
iChunk = 1;
Nts = totalSamples;
Nc = TotalChannels;
Nchunk = ceil(Nts/ChunkSize);

% Open raw Intan files
origFile_id = fopen(origFile, 'r'); %open the raw file

fprintf('Saving Raw Intan data to seperate LFP files ... 000/%0.3d', Nchunk);
while SamplesRead<Nts %while we haven't processed all samples in the files,
    
    fprintf('\b\b\b\b\b\b\b%0.3d/%0.3d', iChunk, Nchunk);
    
    % Read in this chunk
    Ntc = min(ChunkSize, Nts-SamplesRead); % Number samples for this chunk
    S(:,1:Ntc) = fread(origFile_id, [Nc Ntc], 'int16');
    
    for iC = 1:nChan %for each channel write the temp data
        fwrite(fid_temp{iC}, S(LfpChannel(iC),1:Ntc), 'int16');
    end
    
    % Update how many samples we've read
    SamplesRead = SamplesRead + Ntc;
    iChunk = iChunk + 1;    
end
fclose(origFile_id);

% Close the temp files
for iC = 1:nChan 
    fclose(fid_temp{iC}); %close it
end

writeTimeData = 0;

fprintf('Extracting LFPs for %s',SSN)
for t = 1:nChan %for each channel

    fprintf('\b\b\b\b\b\b\b\b\b\b\b%0.2d / %0.2d ...', t, nChan)
    
    % Find where in the map this channel is
    channMapIdx = channel_map == LfpChannel(t);
    
    % If we have data for this sensor
    if valids(channMapIdx)
        tempFileName = fn_temp{t};
        
        % Load this sensors's data
        
        S = LoadIntanRaw(tempFileName);

        % Decimate
        S = decimate(S, DF, 'fir');

        
        % Save to file
        fileNameOut = [dirOut filesep SSN ...
            sprintf('-%s%s%d_%0.2d.lfp', sensor, probeLetter(channMapIdx), sens(channMapIdx), sensorChan(channMapIdx))];
        WriteIntanLfp(fileNameOut, S);
        
        writeTimeData = 1;
    end
    
    % Remove the temp Data
    delete(fn_temp{t});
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
