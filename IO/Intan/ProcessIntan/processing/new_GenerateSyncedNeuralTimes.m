function [T] = new_GenerateSyncedNeuralTimes(clkFname, dataFname, varargin)
% Generates a matlab-time synced time vector for the Intan neural data
% 
% USAGE
%
%   GenerateSyncedNeuralTimes(clkFname, dataFname, ...
%       'OptArgName', OptArgValue);
%
% INPUT
%   clkFname - Intan DIN (digital input) file w/ clock signal
%   dataFname - Intan DIN (digital input) file w/ data signal
%
% OPTIONAL INPUT
%   fs - sampling frequency in Hz (default = 30000)
%
% OUTPUT
%   T - aligned time vector
%
% May 2017
%   updated Nov 2017 BMH to throw warning and toss invalid timestamps
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

% Updated/reworked Feb 2023 by GWD/UM
% Changed some of how clock and data events are detected. Searched the data
% to make sure things were the way they are expected to be rather than
% blanket assumption of number of data bits. Necessary in case of
% Arduino/Intan loss of signal which causes a frameshift error.

function N = bi2num(D)
    % Convert a binary vector to number
    N = sum(D.*power(2,0:length(D)-1));
end
    
% Optional inputs
fs = 30000; %assume 30kHz sampling rate

% Min/Max times to validate timesync info is good
preTSWindow = 200e-3; % 200ms
postTSWindow = 300e-6; % 300us
byteWindow = 10e-3; % 10ms
numTicksPerByte = 4; % How many rising/falling edges in a byte of clock data
numBytesPerTS = 4; % How many bytes of clock data are provided for each timestamp

maxBadTime = .5; % Tolerance of proportion of times we can disregard

process_varargin(varargin);


% Get the CLOCK data file
fid = fopen(clkFname, 'rb');
sz = dir(clkFname);
CLK = fread(fid, sz.bytes/2, 'int16');
fclose(fid); %close the file

% Get the DATA data file
fid = fopen(dataFname, 'rb');
sz = dir(dataFname);
DATA = fread(fid, sz.bytes/2, 'int16');
fclose(fid);

if isempty(CLK>0) || isempty(DATA>0)
    error('TIMESTAMPS ARE EMPTY!  The files are there but no data in them')
end

risingIdx = 1+find(diff(CLK)>0);
fallingIdx = 1+find(diff(CLK)<0);

% Make sure that the risingIdx always comes before the fallingIdx. If not
% things are misaligned (should not happen and if anything is misaligned
% things are all gonna be off).
validPairs = risingIdx < fallingIdx;
if mean(validPairs) < .8
    error('You have more than 20% of your time alignment data that is bad, something is WRONG')
end
risingIdx(~validPairs) = [];
fallingIdx(~validPairs) = [];

% Get the time lags between rising/falling events
priorDelta = diff([0; risingIdx])/fs;
futureDelta = diff([fallingIdx; 0])/fs;

% Identify the event that marks the TS onset
goodTSIdx = find(priorDelta > preTSWindow & futureDelta > postTSWindow);
ts_Start = risingIdx(goodTSIdx);
ts_End = fallingIdx(goodTSIdx);

% How many TS events do we have. Exclude the last one as we want a window
% to detect the clock data
nEvents = length(goodTSIdx) - 1;
tsvals = nan(nEvents,1);
ts_Start = ts_Start(1:end-1);

% Between the TS events identify the rising/falling bins that correspond to
% the clock data
byteStart = nan(nEvents,numTicksPerByte*numBytesPerTS);
byteEnd = nan(nEvents,numTicksPerByte*numBytesPerTS);
for iX = 1:nEvents
    % What idx do we have between the time stamp windows
    currIdx = goodTSIdx(iX)+1:goodTSIdx(iX+1)-1;
    % There must be the right number
    if length(currIdx) ~= numTicksPerByte*numBytesPerTS
        continue
    end    
    tempPrior = priorDelta(goodTSIdx(iX)+1:goodTSIdx(iX+1)-1);
    tempNext = futureDelta(goodTSIdx(iX)+1:goodTSIdx(iX+1)-1);
    % The total time in the window must be small
    if sum(tempPrior(2:end)) > byteWindow & sum(tempNext(1:end-1)) > byteWindow
        continue
    end
    byteStart(iX,:) = risingIdx(currIdx);
    byteEnd(iX,:) = fallingIdx(currIdx);
    
    % Get the idx of the rising and falling indices for the binary data
    binaryIdx = sort([risingIdx(currIdx);fallingIdx(currIdx)]);
    bvals = DATA(binaryIdx);
        
    tsvals(iX) = bi2num(bvals')/1000; %convert from binary to decimal, and convert from ms to seconds
end

% Identify times that are zero or nan
badTimes = tsvals == 0 | isnan(tsvals);
% Identify times that are not monotinically increasing, or that don't have a
% real time seperation within what would be expected based on the index
% distance and the sampling framerate (wonky times)
for ts = 2:nEvents
    if tsvals(ts) < tsvals(ts-1) | tsvals(ts) - tsvals(ts-1) > 2*ts_Start(ts)-ts_Start(ts-1)/fs
        badTimes(ts) = 1;
    end
end
    
% Reject the bad times
if any(badTimes)
    warning(sprintf('Removing %d bad timestamps',sum(badTimes)))
    if mean(badTimes) > maxBadTime
        error('You have lost over half of your time syncs, something is wrong, or check yourself (override if ABSOLUTLY needed)')
    end  
end
ts_Start(badTimes) = [];
tsvals(badTimes) = [];
nEvents = sum(~badTimes);


% Generate time vector with time values corresponding to Matlab time and
%   indexes corresponding to the neural data
T = zeros(size(DATA));
T(1:ts_Start(1)) = linspace(tsvals(1)-ts_Start(1)/fs, tsvals(1), ts_Start(1));
for ts = 2:nEvents
    T((ts_Start(ts-1)+1):ts_Start(ts)) = linspace(tsvals(ts-1), tsvals(ts), ts_Start(ts)-ts_Start(ts-1));
end
T((ts_Start(end)+1):end) = linspace(tsvals(end)+1/fs, tsvals(end)+(length(DATA)-ts_Start(end))/fs, length(DATA)-ts_Start(end));

end