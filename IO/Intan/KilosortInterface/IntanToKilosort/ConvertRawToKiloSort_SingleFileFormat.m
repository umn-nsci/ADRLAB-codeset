function ConvertRawToKiloSort_SingleFileFormat(dirIn, fnameOut, chanMapFname)
% Convert raw Intan .dat files from each channel into a single 
% KiloSort .dat file.
%
% USAGE
%   ConvertRawToKiloSort(dirIn, fnameOut, chanMapFname);
%
% INPUT
%   dirIn - directory path containing raw Intan files
%   fnameOut - filename for single output Kilosort-format binary data
%   chanMapFname - filename of channel map
%
% OUTPUT
%   Writes raw data in KiloSort-readable format to fnameOut.
%
% June 2017
% Brendan Hasz
% haszx010@umn.edu

% Adapted June 2019 by GWDiehl to receive and manage INTAN single file
% format
% - Also added feature to subtract off a signal (median/mean/individual
% channel) for differential referencing purposes

% David Redish Lab, University of Minnesota Twin Cities

% Settings
ChunkSize = 1000000; %number of samples per chunk



% Load Intan -> TT/Si Probe channel map
[~, channel_map, ~, ~, ~, ~, ~, ~] = ...
    GetChannelMap_kilosort(chanMapFname);

RefType = extractRefTypeFromChannelMap(chanMapFname);
[OriginalChannelList,OriginalChannelsActive] = extractOrigCountsFromChannelMap(chanMapFname);

% Get number of samples in entire recording
Nc = numel(OriginalChannelList(OriginalChannelsActive)); %number of channels in recording
ChannelsToUse = channel_map+1; %Starts at ch 0; Which of the channels are required for the given channel map

fileName = [dirIn filesep 'amplifier.dat'];
sz = dir(fileName);
Nts = sz.bytes/2/Nc; %total number of int16 samples in each raw file

% Open raw Intan files
fid_in = fopen(fileName, 'r'); %open the raw file

% Open Kilosort file to write
fid_out = fopen(fnameOut, 'a'); 

% Write Intan .dat files to single KiloSort .dat file in chunks
S = zeros(Nc, ChunkSize, 'int16'); %array to store chunks
SamplesRead = 0;
iChunk = 1;
Nchunk = ceil(Nts/ChunkSize);
fprintf('Saving Raw Intan data to Kilosort Format ... 000/%0.3d', Nchunk);
while SamplesRead<Nts %while we haven't processed all samples in the files,

    fprintf('\b\b\b\b\b\b\b%0.3d/%0.3d', iChunk, Nchunk);
    
    % Read in this chunk
    Ntc = min(ChunkSize, Nts-SamplesRead); % Number samples for this chunk    
    S(:,1:Ntc) = fread(fid_in, [Nc Ntc], 'int16');
    
    switch RefType
        case 'None'
            % Do nothing
        case 'Median_Selection'
             S = S - nanmedian(S(ChannelsToUse,:),1);
        case 'Mean_Selection'
            S = S - nanmean(S(ChannelsToUse,:),1);
        case 'Median_All'
            S = S - nanmedian(S,1);
        case 'Mean_All'
            S = S - nanmean(S,1);
        otherwise % Define a particular channel to use as ref (as a character)
            S = S - S(str2double(RefType),:);
    end
    
    % Write to the single KiloSort-formatted binary file
    fwrite(fid_out, S(ChannelsToUse,1:Ntc), 'int16');
    
    % Update how many samples we've read
    SamplesRead = SamplesRead + Ntc;
    iChunk = iChunk + 1;
    
end

% Close files

fclose(fid_in);
fclose(fid_out);
fprintf('\nDone.\n');

end