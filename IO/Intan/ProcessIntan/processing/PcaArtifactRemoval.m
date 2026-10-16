function PcaArtifactRemoval(folderName, chanMap, varargin)
% Removes artifacts/noise using Principal components analysis
%
% INPUT
%   folderName - directory path containing raw Intan .dat files
%   chanMap - filename of the channel map
%
% OPTIONAL INPUTS
%   SampleMin - offset in sec from beginning of recording to start the
%       random sample taken for PCA calculation (default = 1800 s)
%   SampleMax - offset in sec from beginning of recording to END the
%       random sample taken for PCA calculation (default = 2400 s)
%   SampleDF - Decimation factor for sample: take every SampleDF points
%       between SampleMin and SampleMax for PCA (default = 5)
%   NumPc - number of principal components to remove for mechanical noise
%       (default = 5)
%   ChunkSize - number of samples per chunk (default = 2M)
%   Suffix - suffix to add to denoised files (default = '_denoised')
%
% OUTPUT
%   Writes the denosied Intan data to new .dat files with suffix _denoised.
%
% NOTE:
%   To denoise the entire files all at once (if the recording duration is
%   sufficiently small, ie <10min or so), pass SampleMin=0, SampleMax=[],
%   and SampleDF=1.  Otherwise the files will be read in as chunks, which
%   could take longer for short recordings.  Files are read in chunk-wise
%   for longer recordings when all data from all channels will not fit into
%   memory.
%
% Mar 2017
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

% Defaults and Optional Arguments
SampleMin = 1800;
SampleMax = 2400;
SampleDF = 5;
ChunkSize = 100*20000;
NumPc = 5;
Suffix = '_denoised';
process_varargin(varargin);

% Get channel -> TT map for this rat
[port, channel_map, ~, ~, SamplingRate, valids] = GetChannelMap(chanMap);
valid_chans = find(valids); %indexes of channels which are used
ind = valid_chans(1); %first valid channel

% Get number of samples in entire recording
fileName = [folderName filesep 'amp-' port(ind) ...
    sprintf('-%0.3d.dat', channel_map(ind))];
sz = dir(fileName);
Nts = sz.bytes/2; %total number of int16 samples in the file

% If we want the whole recording
if SampleDF==1 && SampleMin==0 && isempty(SampleMax)
    Ns = Nts; %all int16 samples in the file
else
    Ns = floor((SampleMax-SampleMin)*SamplingRate/SampleDF); % # samples
end

% Load some sample data
Nc = numel(valid_chans); %number of valid channels
fprintf('Denoising...\n')
fprintf('  Loading channel %0.3d/%0.3d ...', 1, Nc)
S = zeros(Ns, Nc, 'int16'); %array to hold samples
for iCo = 1:Nc %for each channel,
    iC = valid_chans(iCo); %get true id of the iCo-th valid channel
    fprintf('\b\b\b\b\b\b\b\b\b\b\b%0.3d/%0.3d ...', iCo, Nc)
    fileName = [folderName filesep 'amp-' port(iC) ...
        sprintf('-%0.3d.dat', channel_map(iC))]; %name of file to load
    fid = fopen(fileName, 'r'); %open file
    fseek(fid, 2*SampleMin*SamplingRate, 'bof'); %move to start of sample
    S(:,iCo) = fread(fid, Ns, 'int16', 2*(SampleDF-1)); %read samples
    fclose(fid); %close the file
end
S = double(S); %convert to double for PCA

% Normalize
fprintf('\n  Normalizing...\n')
Smean = mean(S,1);
Sstd = std(S,[],1);
Sn = bsxfun(@minus,S,Smean); %normalize: subtract mean
Sn = bsxfun(@rdivide,Sn,Sstd); %normalize: divide by std dev

% Find principal component weights
fprintf('  Computing principal components...\n')
[EV, ~] = eig(cov(Sn)); %get eigenvectors
DNC = EV(:,1:end-NumPc); %all except the top NumPc principal components

% If we loaded everything into memory,
if SampleDF==1 && SampleMin==0 && isempty(SampleMax)
    fprintf('  Denoising...\n')
    Sn = (Sn * DNC) * DNC'; %denoise
    Sn = bsxfun(@times,Sn,Sstd); %un-normalize: multiply by std dev
    Sn = bsxfun(@plus,Sn,Smean); %add mean back
    for iCo = 1:Nc %write each denoised file
        iC = valid_chans(iCo); %get true id of the iCo-th valid channel
        fname_out = [folderName filesep 'amp-' port(iC) ...
            sprintf('-%0.3d', channel_map(iC)) Suffix '.dat'];
        fid = fopen(fname_out, 'w');
        fwrite(fid, int16(Sn(:,iCo)), 'int16'); %write denoised channel
        fclose(fid);
    end
    return;
end

% Open all files
fid_in = cell(Nc, 1);  %cell array of file pointers
fid_out = cell(Nc, 1); %and for output files
for iCo = 1:Nc
    iC = valid_chans(iCo); %get true id of the iCo-th valid channel
    fname_in = [folderName filesep 'amp-' port(iC) ...
        sprintf('-%0.3d.dat', channel_map(iC))];
    fname_out = [folderName filesep 'amp-' port(iC) ...
        sprintf('-%0.3d', channel_map(iC)) Suffix '.dat'];
    if exist(fname_out, 'file') == 2 %if the denoised file already exists
        delete(fname_out); %delete it, since we don't want to append to it
    end
    fid_in{iCo} = fopen(fname_in, 'r');
    fid_out{iCo} = fopen(fname_out, 'a'); %because you'll append each chunk!
end
    
% Transform all of signal in chunks (cuz can't load all into memory!)
S = zeros(ChunkSize, Nc, 'int16'); %array to store chunks
SamplesRead = 0;
iChunk = 1;
Nchunk = ceil(Nts/ChunkSize);
fprintf('  Denoising chunk %0.3d/%0.3d ...', 1, Nchunk)
while SamplesRead<Nts %while we haven't denoised all samples in the files,
    
    fprintf('\b\b\b\b\b\b\b\b\b\b\b%0.3d/%0.3d ...', iChunk, Nchunk)
    
    % Read in this chunk
    Ntc = min(ChunkSize, Nts-SamplesRead); % Number samples for this chunk 
    for iC = 1:Nc % read a chunk from each channel
        S(1:Ntc,iC) = fread(fid_in{iC}, Ntc, 'int16');
    end
    
    % Normalize this chunk
    Sn = bsxfun(@minus,double(S),Smean); %subtract mean
    Sn = bsxfun(@rdivide,Sn,Sstd); %divide by std dev

    % Denoise this chunk
    Sn = (Sn * DNC) * DNC';
    
    % Un-normalize
    Sn = bsxfun(@times,Sn,Sstd); %multiply by std dev
    S = bsxfun(@plus,Sn,Smean); %add mean back
    
    % Append columns of ThisChunkDenoised to each channel's denoised file
    for iC = 1:Nc %append to each denoised file
        fwrite(fid_out{iC}, int16(S(1:Ntc,iC)), 'int16');
    end
        
    % Update how many samples we've read
    SamplesRead = SamplesRead + Ntc;
    iChunk = iChunk + 1;
    
end

% Close all files
for iC = 1:Nc
    fclose(fid_in{iC});
    fclose(fid_out{iC});
end

fprintf('\n  done.\n')

end