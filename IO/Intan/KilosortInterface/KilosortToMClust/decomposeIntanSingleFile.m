
function [fn_temp] = decomposeIntanSingleFile(origFile,dirOut,NChan,varargin)


% origFile - Original FullChanel intan .dat file
% dirOut - which directory will the individual channels be saved in
% NChan - how many channels are in the original file

% fn_temp - cell array of the file names of the deconstructed channels

ChunkSize = 1000000;
process_varargin(varargin);


sz = dir(origFile);
totalSamples = sz.bytes/2/NChan;

fn_temp = cell(NChan, 1);  %cell array of file names
fid_temp = cell(NChan, 1);  %cell array of file pointers

for iC = 1:NChan %for each sensor,
    
    fn_temp{iC} = [dirOut filesep 'temp' ...
        sprintf('-%0.3d.dat', iC)];

    fid_temp{iC} = fopen(fn_temp{iC}, 'wb'); %create a new file
    fclose(fid_temp{iC}); %close it
    fid_temp{iC} = fopen(fn_temp{iC}, 'ab'); %reopen the file to append to it
end

% Write Intan .dat files to seperate files for each LFP channel
S = zeros(NChan, ChunkSize, 'int16'); %array to store chunks
SamplesRead = 0;
iChunk = 1;
Nts = totalSamples;
Nchunk = ceil(Nts/ChunkSize);

% Open raw Intan files
origFile_id = fopen(origFile, 'r'); %open the raw file

fprintf('Saving SingleFile Intan data into seperate Channel files ... 000/%0.3d', Nchunk);
while SamplesRead<Nts %while we haven't processed all samples in the files,
    
    fprintf('\b\b\b\b\b\b\b%0.3d/%0.3d', iChunk, Nchunk);
    
    % Read in this chunk
    Ntc = min(ChunkSize, Nts-SamplesRead); % Number samples for this chunk
    S(:,1:Ntc) = fread(origFile_id, [NChan Ntc], 'int16');
    
    for iC = 1:NChan
        fwrite(fid_temp{iC}, S(iC,1:Ntc), 'int16');
    end
    
    % Update how many samples we've read
    SamplesRead = SamplesRead + Ntc;
    iChunk = iChunk + 1;    
end
fclose(origFile_id);

% Close the temp files
for iC = 1:NChan 
    fclose(fid_temp{iC}); %close it
end


