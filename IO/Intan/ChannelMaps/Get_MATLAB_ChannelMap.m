function [port, channel_map, sensor, headstage, fs, connected, sensorChan ,xcoords, ycoords, probeLetter] = Get_MATLAB_ChannelMap(chanMap,varargin)
% Load the channel map
%
% USAGE
%   [port, channel_map, tets, headstage] = GetChannelMap(chanMap);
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

% Updated Nov 13 2020 GWD
% Updated Aug 22 2022 GWD

% These can be used to bipass the checks on the channel map. In general
% these should not be done (as if your channel map does not pass you have
% problems), but for legacy channel maps this may be necessary.
checkIsSorted = 1;
checkHasAllFields = 1;

process_varargin(varargin);

% Load the channel map variables from text file
if exist(chanMap, 'file')==2
    filedir = dir(chanMap);
    if isempty(filedir)
        error(['Could not open file ' fname '. Does it exist?'])
    end
    eval(fileread(chanMap))
    % Channel maps before Summer 2022 naming conventions. Cant pass some
    % checks
    legacyMap = ~exist('probeLetter','var'); 
    % DBC probe Channel maps cant pass a sorting check
    DBC_Probe = exist('DBC_Probe','var') & DBC_Probe==true;
    
    if checkIsSorted & ~legacyMap & ~DBC_Probe
        assert(CheckChannelMapIsSorted(chanMap),...
            'You have an issue with the sorting or copy/pasting within your channel map')
    end
else
    error(['Channel map file does not exist: ' chanMap])
end

if checkHasAllFields
    % Check that variables were loaded correctly
    vars = {'port', 'channel_map', 'sensor', 'headstage', 'fs', 'connected', 'sensorChan', 'xcoords', 'ycoords', 'probeLetter'};
    for iV = 1:length(vars)
        if exist(vars{iV}, 'var')~=1
            if ~legacyMap && strcmp(vars{iV},'probeLetter')
                error(['No variable ' vars{iV} ' in Channel map file ' chanMap])
            end
        end
    end
end

end