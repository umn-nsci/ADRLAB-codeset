function Convert_Intan_RawData_to_KiloSort(fd_in, ks_fn_out, port, channel_map_fn, options)
% Convert raw Intan .dat files from each channel into a single 
% KiloSort .dat file.
%
% USAGE
%   Convert_Intan_RawData_to_KiloSort(dirIn, fnameOut, chanMapFname);
%
% INPUT
%   fd_in - directory path containing raw Intan files
%   ks_fn_out - filename for single output Kilosort-format binary data
%   port
%   channel_map_fn - filename of channel map
% 
% varargin
%   referencing_type = 'Median', can also be 'None', 'Mean', or a number
%
% OUTPUT
%   Writes raw data in KiloSort-readable format to fnameOut.
%
% June 2017 Brendan Hasz haszx010@umn.edu
% ADR 2024

% Settings
arguments
    fd_in 
    ks_fn_out
    port
    channel_map_fn
    options.referencing_rule = 'None';  
    options.ChunkSize = 1e6; %number of samples per chunk
    options.max_chunks = inf; %inf;  % use inf for all
end

    switch options.referencing_rule
        case 'None', fprintf('No referencing.\n');
        case 'Median', fprintf('Median referencing, all channels.\n');
        case 'Mean', fprintf('Mean referencing, all channels.\n');
        otherwise 
            iRef = str2num(options.referencing_rule);
            if ~isempty(iRef) && iRef >= 0 && iRef < nChannels
                fprintf('Referencing against channel %d.\n', iRef)
            else
                error('Unkonwn referencing rule.');
            end
    end


% Get number of samples in entire recording
data_fn = FindFiles(sprintf('amp-%c-???.dat', port), 'StartingDirectory', fd_in);
sz = dir(data_fn{1});
nSamples = sz.bytes/2; %total number of int16 samples in each raw file

% Load Intan -> TT/Si Probe channel map
[port, channel_map] = GetChannelMap(channel_map_fn);

% Open raw Intan files

nChannels = length(data_fn); % number of channels

fid_in = cell(nChannels, 1);  
for iC = 1:nChannels
    fid_in{iC} = fopen(data_fn{iC}, 'r'); 
end

% Open Kilosort file to write - discared old contents (permission = "w")
if exist(ks_fn_out, "file")
    warning('%s already exists.  Overwriting it.', ks_fn_out);
end
fid_out = fopen(ks_fn_out, 'w'); 

% Write Intan .dat files to single KiloSort .dat file in chunks

S = zeros(nChannels, options.ChunkSize, 'int16'); 
SamplesRead = 0;
iChunk = 1;
nChunk = ceil(nSamples/options.ChunkSize);

fprintf('Saving Raw Intan data to Kilosort Format ... 000/%0.3d', nChunk);

while (SamplesRead < nSamples) && (iChunk < options.max_chunks)

    fprintf('\b\b\b\b\b\b\b%0.3d/%0.3d', iChunk, nChunk);
    
    % Read in this chunk
    nTc = min(options.ChunkSize, nSamples-SamplesRead); % Number samples for this chunk 
    for iC = 1:nChannels 
        S(iC, 1:nTc) = fread(fid_in{iC}, nTc, 'int16');
    end
    
    switch options.referencing_rule
        case 'None'
            % Do nothing
        case 'Median'
            S = S - nanmedian(S,1);
        case 'Mean'
            S = S - nanmean(S,1);
        otherwise 
            iRef = str2num(options.referencing_rule);
            if ~isempty(iRef) && iRef >= 0 && iRef < nChannels
                S = S - S(iRef,:);
            else
                error('Unkonwn referencing rule.');
            end
    end
    
    % Write to the single KiloSort-formatted binary file
    fwrite(fid_out, S(:,1:nTc), 'int16');
    
    % Update how many samples we've read
    SamplesRead = SamplesRead + nTc;
    iChunk = iChunk + 1;
    
end

% Close files
cellfun(@fclose, fid_in);    
fclose(fid_out);

fprintf('\nDone.\n');

end