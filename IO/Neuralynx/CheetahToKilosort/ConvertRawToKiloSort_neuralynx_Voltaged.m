function ConvertRawToKiloSort_neuralynx_Voltaged(dirIn, fnameOut, chanMapFname, varargin)
% Convert raw Neuralynx .ncs files from each channel into a single 
% KiloSort .dat file.

% This version additionally reads the Nlx header and converts data into raw
% (uV) voltage values, also reinverts data if it was initially inverted by Nlx
% during acquisition

%
% USAGE
%   ConvertRawToKiloSort_neuralynx(dirIn, fnameOut, chanMapFname);
%
% INPUT
%   dirIn - directory path containing raw Neuralynx files
%   fnameOut - filename for single output Kilosort-format binary data
%   chanMapFname - filename of channel map
%
% OPTIONAL INPUT
%   AddSsn - whether to prepend the filename with the SSN (default=True)
%
% OUTPUT
%   Writes raw data in KiloSort-readable format to fnameOut.
%
% Feb 2020
% GWDiehl, adapted from 'ConvertRawToKiloSort_neuralynx' written by:

% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities


% Read raw neuralynx csc files
function [cscO] = LoadNlxCsc(fnCSC, offset, N)
    NlxVoltageConvert = 1.5e-4; % Hardcoded ballpark based on GWD experience
    
    % If nsamples is empty, read all samples
    if isempty(N)
        [~, ~, cscO, Hdr] = Nlx2MatCSC( fnCSC, [1 0 1 0 1], true, 1, [] );
        
        % Convert data to mV from Nlx units
        ADBitVolts = extractNlxVoltageFromHeader(Hdr);        
        if isnan(ADBitVolts)
            ADBitVolts = NlxVoltageConvert;
        end
        % Convert data to uV
        cscO = cscO*ADBitVolts*1000; 
        
        % Negate because Nlx flips data
        InvertData = reinvertNlxData(Hdr);
        if InvertData
            cscO = -cscO; 
        end
        
        cscO = reshape(cscO, numel(cscO), 1);
        return;
    end
    
    % Otherwise figure out what records range needed
    i0 = floor(offset/512); %neuralynx record blocks are 512 samples
    i1 = ceil((offset+N)/512);
    recordsRange = [i0 i1];
    
    % And load the desired records
    [~,~,cscO,Hdr] = Nlx2MatCSC(fnCSC, [1 0 1 0 1], true, 2, recordsRange);
    
    % Convert data to mV from Nlx units
    ADBitVolts = extractNlxVoltageFromHeader(Hdr);
    if isnan(ADBitVolts)
        ADBitVolts = NlxVoltageConvert;
    end
    % Convert data to uV
    cscO = cscO*ADBitVolts*1000;
    
    % Negate because Nlx flips data
    InvertData = reinvertNlxData(Hdr);
    if InvertData
        cscO = -cscO;
    end
        
    cscO = reshape(cscO, numel(cscO),1);
    
    % Then clip to be the offset + N that we wanted
    cscO = cscO((offset-512*i0)+(1:N));
    
end

% Optional arguments
AddSsn = true; 
process_varargin(varargin);

% Settings
ChunkSize = 1000000; %number of samples per chunk
SSN = SSNFromPath([dirIn filesep]);

% Load Neuralynx -> TT/Si Probe channel map
[~, channel_map, ~, ~, ~, ~, ~, ~] = ...
    GetChannelMap_kilosort(chanMapFname);

% Get number of samples in entire recording
if AddSsn
    fileName = [dirIn filesep SSN '-P' sprintf('%0.2d',channel_map(1)) '.ncs'];
else
    fileName = [dirIn filesep 'P' sprintf('%0.2d',channel_map(1)) '.ncs'];
end
Nts = length(LoadNlxCsc(fileName, 0, [])); %total # samples

% Get raw Neuralynx data filenames
Nc = numel(channel_map); %number of channels
channel_map_t = channel_map'; %transpose channel map so sensors are grouped
fname_in = cell(Nc, 1);  %cell array of inputfilenames
for iC = 1:Nc %for each channel,
    if AddSsn
        fname_in{iC} = [dirIn filesep SSN '-P' sprintf('%0.2d',channel_map_t(iC)) '.ncs'];
    else
        fname_in{iC} = [dirIn filesep 'P' sprintf('%0.2d',channel_map_t(iC)) '.ncs'];
    end
end

% Open Kilosort file to write
fid_out = fopen(fnameOut, 'a');

% Write Neuralynx .ncs files to single KiloSort .dat file in chunks
S = zeros(Nc, ChunkSize); %array to store chunks
SamplesRead = 0;
iChunk = 1;
Nchunk = ceil(Nts/ChunkSize);
fprintf('Saving Raw Neuralynx data to Kilosort Format ... 000/%0.3d', Nchunk);
while SamplesRead<Nts %while we haven't processed all samples in the files,

    fprintf('\b\b\b\b\b\b\b%0.3d/%0.3d', iChunk, Nchunk);
    
    % Read in this chunk
    Ntc = min(ChunkSize, Nts-SamplesRead); % Number samples for this chunk 
    for iC = 1:Nc % read a chunk from each channel
        S(iC,1:Ntc) = LoadNlxCsc(fname_in{iC}, SamplesRead, Ntc);
    end
    
    % Write to the single KiloSort-formatted binary file
    fwrite(fid_out, S(:,1:Ntc), 'int16');
    
    % Update how many samples we've read
    SamplesRead = SamplesRead + Ntc;
    iChunk = iChunk + 1;
    
end

% Close output file
fclose(fid_out);
fprintf('\nDone.\n');

end