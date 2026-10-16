function [port, channel_map, sensor, headstage, fs, xcoords, ycoords, connected, sensorChan, probeLetter] = GetChannelMap_kilosort(chanMap)
% Load the channel map
%
% USAGE
%   [port,channel_map,sensor,headstage,fs,xcoords,ycoords,connected] = ...
%       GetChannelMap(chanMap);
%
% INPUT
%   chanMap - filename of the channel map to load
%
% OUTPUT
%   port - Intan port for each channel
%   channel_map - Intan channel 
%   sensor - Sensor/TT# each channel belongs to
%   headstage - Headstage # each channel belongs to
%   fs - sampling frequency (scalar in Hz)
%   connected - What channels aren't dead (boolean array)
%   sensorChan - Channel Number on each sensor; In conjunction with
%       'sensor' and 'probeLetter' informs the processed filename
%   xcoords - Physical X location of each channel
%   ycoords - Y Location of each channel
%   probeLetter - Letter assigned to the probe that the channel was
%       recorded on
%
% Nov 2017
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

% Updated Aug 2022 GWD

% Load the channel map variables from text file
if exist(chanMap, 'file')==2
    filedir = dir(chanMap);
    if isempty(filedir)
        error(['Could not open file ' fname '. Does it exist?'])
    end
    eval(fileread(chanMap))
    
%     assert(CheckChannelMapIsSorted(chanMap),...
%         'You have an issue with the sorting or copy/pasting within your channel map')    
else
    error(['Channel map file does not exist: ' chanMap])
end

% Check if port exists
if exist('port', 'var')~=1
    port = nan;
end

end