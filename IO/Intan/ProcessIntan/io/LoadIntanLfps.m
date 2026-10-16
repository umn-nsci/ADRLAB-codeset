function [L, T] = LoadIntanLfps(varargin)
% Loads LFPs
% 
% USAGE
%
%   LoadIntanLfps;
%
%   OR
%
%   LoadIntanLfps(InputDirectoryName);
%
%   OR
%
%   LoadIntanLfps(InputDirectoryName, Sensor);
%
% INPUT (optional)
%   InputDirectoryName - directory with .lfp files (default = current dir)
%   Sensor - string with type of sensor to use, e.g. 'TT' (default) or 'Si'
%
% OUTPUT
%   L - LFP data
%         If Sensor is 'TT', this is an N x T matrix, where N is the 
%           number of LFP samples and T is the number of tetrodes.
%         If Sensor is 'Si', this is an N x C x S matrix, where N is the 
%           number of LFP samples, C is the number of channels per shank,
%           and S is the number of shanks.
%   T - times of LFP samples (Nsamples-length vector)
%
% Apr 2017
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities
%
% Oct 2020
% PJCunningahm - added a check on ln. 83 to make sure function doesn't try
% and load .lfp files that do not exist (i.e., .lfp files for dead
% channels). In addition, L is now nan initialized rather tham zero initialized (ln. 69 & 78)


% Inputs
dirIn = pwd;
sensor = 'TT'; %assume tetrodes
if length(varargin)==1 && ischar(varargin{1})
    dirIn = varargin{1};
end
if length(varargin)==2 && ischar(varargin{1}) && ischar(varargin{2})
    dirIn = varargin{1};
    sensor = varargin{2};
end

% Get SSN and rat ID
SSN = SSNFromPath([dirIn filesep]);
rat = SSN(1:4);

% Get channel -> TT map for this rat
[parentPath, ~] = fileparts(dirIn);
chanMap = fullfile(parentPath, [rat '_channel_map_' sensor '.txt']);
[~, ~, sens, ~, ~] = GetChannelMap(chanMap);
Ns = size(sens, 1); %number of sensors
Nc = size(sens, 2); %number of sensors per channel

% Load LFP time vector
fname = [dirIn filesep SSN '-LfpTime.dat'];
T = LoadIntanLfpTime(fname);
N = length(T); %number of LFP samples

% Load LFPs for tetrodes
if strcmp(sensor, 'TT')
    L = nan(N, Ns);
    for iT = 1:Ns
        fname = [dirIn filesep SSN ...
                 sprintf('-%s%0.2d.lfp', sensor, sens(iT))];
        L(:,iT) = LoadIntanLfp(fname);
    end
    
% Load LFPs for Si probes
elseif strcmp(sensor, 'Si')
    L = nan(N, Nc, Ns);
    for iS = 1:Ns
        for iC = 1:Nc
            fname = [dirIn filesep SSN ...
                     sprintf('-%s%0.2d_%0.2d.lfp', sensor, sens(iS), iC)];
            if ~exist(fname)
                continue
            end
            L(:,iC,iS) = LoadIntanLfp(fname);
        end
    end
    
% Unsupported sensor type
else
    error('Only supported sensor types are TT and Si') 
end


end
