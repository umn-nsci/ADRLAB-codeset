function ProcessNlxLFPforIntan(dirIn, dirOut, chanMap, sensor, varargin)
% Writes LFP data that was recorded using a Nlx system into the format of
% processed Intan Data (.NCS files --> .LFP files)
%
% INPUT
%   dirIn - directory path containing raw Nlx .ncs files
%   dirOut - directory path to write LFP files to
%   chanMap - filename of the channel map
%   sensor - sensor string ('TT' or 'Si' or 'Ref')
%
% OPTIONAL INPUTS:
%
%  Either pass name-value pairs as additional arguments, or a single
%  additional argument which is a cell array of name-value pairs:

%
%  LFP EXTRACTION
%   LfpFs - sampling frequency of LFP (in Hz, default = 2000)
%   LfpChannel - tetrode channel (or vector of channels for each TT) to use
%       for the LFP. Set to -1 to save LFP from ALL the channels
%
% OUTPUT
%   Writes .lfp files with decimated lowpassed lfps.
%
%
%
% Nov 2019
% Geoffrey Diehl
% gdiehl@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

% Adapted from ProcessIntanData/ExtractLfps by B Hasz
% Adjusted Aug 2022 for new naming conventions GWD

%% Parse optional inputs


% LFP extraction
LfpFs = 2000;
LfpChannel = 1;
NlxConversionFactor = 1e-6;
NlxVoltageConvert = 1.5e-4; % Converts to mV
AddSsn = true;

% Parse arguments
if ~isempty(varargin)
    if length(varargin)==1 % 1 arg: cell array list of name-value pairs
        process_varargin(varargin{1});
    else % additional args: list of name-value pairs
        process_varargin(varargin);
    end
end


%% Check directories exist
if ~exist(dirIn, 'dir')
    error('Input folder does not exist')
end
if ~exist(dirOut, 'dir')
    mkdir(dirOut);
end


%% Get the channel map
[~, channel_map, sens, ~, SamplingRate, valids, sensorChan, ~, ~, probeLetter] = GetChannelMap(chanMap);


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
        
        % Load this sensors's data
        if AddSsn            
            fileNameIn = [dirIn filesep ssn '-P' sprintf('%0.2d.ncs', channel_map(channMapIdx))];
        else
            fileNameIn = [dirIn filesep 'P' sprintf('%0.2d.ncs', channel_map(channMapIdx))];
        end
        
        [T, sampRate, S, Hdr] = Nlx2MatCSC( fileNameIn, [1 0 1 0 1], true, 1, [] );
        
        % Convert data to microvolts
        ADBitVolts = extractNlxVoltageFromHeader(Hdr);        
        if isnan(ADBitVolts)
            ADBitVolts = NlxVoltageConvert;
        end
        S = S*ADBitVolts*1000; 
        
        % Negate because Nlx flips data
        InvertData = reinvertNlxData(Hdr);
        if InvertData
            S = -S; 
        end
        
        SFull = S(:);
        % Decimate
        SDown = decimate(SFull, DF, 'fir');
        
        
         % Save to file
        fileNameOut = [dirOut filesep SSN ...
            sprintf('-%s%s%d_%0.2d.lfp', sensor, probeLetter(channMapIdx), sens(channMapIdx), sensorChan(channMapIdx))];
        WriteIntanLfp(fileNameOut, SDown);
        
        writeTimeData = 1;        
    end
    
end


%% Generate LFP time file

if writeTimeData
    %Convert to seconds
    T = T*NlxConversionFactor;
    % Populate the full time range
    TimeDiff = median(diff(T));
    NumberSamples = length(S(:,1));
    Times = (0:NumberSamples - 1)*(TimeDiff/NumberSamples);
    T_1 = repmat(Times',1,length(T));
    T_2 = repmat(T,NumberSamples,1);
    T = T_2 + T_1;
    TFull = T(:);    
    
    % Find times of LFP samples
    xl = linspace(1, length(TFull), length(SDown)); %noninteger indexes to sample time
    Tl = interp1(1:length(TFull), TFull, xl); %interpolate samples
    
    % Write LFP time aligned
    fileNameOut = [dirOut filesep SSN '-LfpTime.dat'];
    fid = fopen(fileNameOut, 'w');
    fwrite(fid, Tl, 'double');
    fclose(fid);
end

fprintf('  done.\n')

end
