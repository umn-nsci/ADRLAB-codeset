function [T] = GenerateSyncedNeuralTimes(clkFname, dataFname, varargin)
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

function N = bi2num(D)
    % Convert a binary vector to number
    N = sum(D.*power(2,0:length(D)-1));
end
    
% Optional inputs
fs = 30000; %assume 30kHz sampling rate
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
    warning('TIMESTAMPS ARE EMPTY!  The files are there but no data in them')
end

%Get rising/falling clock edge inds
cinds = 1+find(diff(CLK)); 

%%%%
% FIND THE SET OF THE RISING/FALLING EDGES THAT ARE THE INITIAL ts MARKER.
% THEN FIND IF THERE ARE 32 SUBSEQUENT RISING/FALLING EDGES CORRESPONDING
% TO THE 8 BITS (THESE MUST BE 4 SETS OF 8 RISING EDGES EACH IN CLOSE
% SEQUENCE). IF THERE ARE NOT THE FULL SET OF 8 BITS, DISREGARD THE FULL TS
% PULSE AND MOVE TO THE NEXT ONE.

% TS_START: RISING EDGE PRECEEDED BY > 100MS; FALLING EDGE SUCEEDED BY >
% 500US
% TS_BITS: RISTING/FALLING WITH 8 EVENTS IN A 500US WINDOW
% TS_BIT_SEQUENCE: 4 TS_BIT EVENTS BETWEEN TS_STARTS AND WITHIN A 10MS
% WINDOW
%     NOTE: "TIMES" HERE ARE CALCULATED BY BIN INDEX DEVIDED BY SAMPLING
%     RATE (NORMALLY 30K)

% TAKE RISING AND FALLING BINS ON THE TS_BIT_SEQUENCE, TRANSLATE DATA FROM
% THOSE BINS INTO TIME


% Get inds of each timestamp, and their binary values
Nts = length(cinds)/34; %number of timestamps

tsinds = zeros(Nts, 1); %index at the start of each timestamp
tsvals = zeros(Nts, 1); %values of each timestamp (ms since MatlabTime=0)

for ts = 1:Nts
    st_ind = (ts-1)*34+1; %index of the 1st pulse of this timestamp
    tsinds(ts) = cinds(st_ind); %index @ start of first pulse in this t.s.
    bvals = DATA(cinds(st_ind+2:st_ind+33)); %data value @ each clk edge for this t.s.
    %tsvalTemp = bi2num(bvals')/1000; 
    tsvals(ts) = bi2num(bvals')/1000; %convert from binary to decimal, and convert from ms to seconds
end

if any(tsvals == 0)
    warning('Removing bad timestamps')
    tsvals = tsvals(~(tsvals == 0));
end

% Reject timestamps which are wildly different than what's expected
valid = true(size(tsvals));
for ts = 2:Nts
    if abs(tsvals(ts)-tsvals(ts-1)) > 2*abs(tsinds(ts)-tsinds(ts-1))/fs
        valid(ts) = false;
    end
end
if nnz(~valid)>0
    warning('SOME TIMESTAMPS WERE INVALID!  Tossed invalid timestamps')
end
tsinds = tsinds(valid);
tsvals = tsvals(valid);
Nts = nnz(valid);

% Generate time vector with time values corresponding to Matlab time and
%   indexes corresponding to the neural data
T = zeros(size(DATA));
T(1:tsinds(1)) = linspace(tsvals(1)-tsinds(1)/30000, tsvals(1), tsinds(1));
for ts = 2:Nts
    T((tsinds(ts-1)+1):tsinds(ts)) = linspace(tsvals(ts-1), tsvals(ts), tsinds(ts)-tsinds(ts-1));
end
T((tsinds(end)+1):end) = linspace(tsvals(end)+1/30000, tsvals(end)+(length(DATA)-tsinds(end))/30000, length(DATA)-tsinds(end));


end