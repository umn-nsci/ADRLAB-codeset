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
% Nov 2019, updated Nov 2017
% Geoffrey Diehl
% gdiehl@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

% Adapted from ProcessIntanData/ExtractLfps by B Hasz


%% Parse optional inputs


% LFP extraction
LfpFs = 2000;
LfpChannel = 1;
NlxConversionFactor = 1e-6;
NlxVoltageConvert = 1.5e-4; % Converts to mV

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


%% Extract LFPs

%% Get the channel map
[port, channel_map, sens, ~, SamplingRate, valids] = GetChannelMap(chanMap);
Nsens = size(channel_map, 1); %number of sensors


%% Calculate decimation factor
DF = SamplingRate/LfpFs;


%% Make Lfp channel a vector if it's not
if numel(LfpChannel)==1 && LfpChannel>0
    LfpChannel = LfpChannel*ones(Nsens,1);
end


%% Get LFP for ALL channels
if numel(LfpChannel)==1 && LfpChannel==-1
    fprintf('Extracting LFPs for ALL channels...\n');
    PerSensorCount = zeros(size(sens,1),1);
    Nsens = numel(channel_map);
    port = port(:);
    channel_map = channel_map(:);
    sens = sens(:);
    valids = valids(:);
    LfpChannel = ones(Nsens,1);
    AllChannels = true;
else
    AllChannels = false;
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


fprintf('Extracting LFPs for %s...\n  %s  01 / %0.2d',SSN,sensor,Nsens)
for t = 1:Nsens %for each sensor,
    
    fprintf('\b\b\b\b\b\b\b\b\b\b\b%0.2d / %0.2d ...', t, Nsens)
    
    % If we have data for this sensor
    if valids(t,LfpChannel(t))        
        
        % Load this sensors's data
        fileNameIn = [dirIn filesep 'P' sprintf('%0.2d.ncs', channel_map(t,LfpChannel(t)))];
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
        
        % Set up per-channel string
        pcs = '';
        if AllChannels
            PerSensorCount(sens(t)) = PerSensorCount(sens(t)) + 1;
            pcs = sprintf('_%0.2d', PerSensorCount(sens(t)));
        end
        
        % Save to file
        fileNameOut = [dirOut filesep SSN ...
            sprintf('-%s%0.2d%s.lfp', sensor, sens(t), pcs)];
        WriteIntanLfp(fileNameOut, SDown);
        
    end
    
end


%% Generate LFP time file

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

fprintf('  done.\n')

end
