function [xLoc, yLoc] = IdentifyRecordingXY(channelName,channelMapFile)

% Utalize a standardized channel map to extract the XY locational position
% of a processed unit or lfp channel. Input a str or cell array of the name
% of the requist phys channel (either LFP channel or the specific WF
% channels) in the SiXX_YY or TTXX_YY formating. Any additional info prior
% to the Si/TT is ignored but file names MUST end in the above formating.
% Output XY locations will be according to matched data in the channel map
% file and layed out in the same element orientation as channelName input.
%
% Inputs
% channelName - Str or cell array of channel names using the SiXX_YY or
%       TTXX_YY convention.
% channelMapFile - The file name of the channel_map.txt that corresponds to
%       the provided channels. NOTE: Only channels that all utalize the
%       same channel map can be processed together.
%
% Outputs
% xLoc/yLoc - The X (horiz) and Y (vert) location of the requested channels
%       as detemined from entries in the channel map.

% GWD Nov 13 2020


%%

% If it is only a single channel name convert it to a cell
if ischar(channelName)
    channelName = {channelName};
end

% Identify total channels and initalize outputs
nChan = numel(channelName);
xLoc = nan(size(channelName));
yLoc = nan(size(channelName));

[~, ~, sensor, ~, ~, ~, sensorChan ,xcoords, ycoords] = GetChannelMap(channelMapFile);

for iC = 1:nChan
    currName = channelName{iC};
    
    % Remove everything on the name down to just the sensor and channel
    % (SSN, Si, TT, etc.)
    if contains(currName,'Si')
        beginName = strfind(currName,'Si') + 2;
        currName = currName(beginName:end);
    elseif contains(currName,'TT')
        beginName = strfind(currName,'Si') + 2;
        currName = currName(beginName:end);
    end
    
    % Remove any extensions from the back end
    if contains(currName,'.')
        endName = strfun(currName,'.');
        currName = currName(1:endName(1)-1);
    end
    
    % Split into sensor and sensorChan designations
    splitName = split(currName,'_');
    if length(splitName) ~=2
        error('Your file name %s does not have the requisite Sensor and Channel Numbers',channelName{iC}) 
    end
    sensorName = str2double(splitName(1));
    chanName = str2double(splitName(2));
    
    % Identify the index in the channel map and extract the location
    chanMapIdx = (sensor == sensorName) & (sensorChan == chanName);
    if ~any(chanMapIdx)
        error('You dont seem to have corresponding channel map info for %s',channelName{iC})
    end
    
    xLoc(iC) = xcoords(chanMapIdx);
    yLoc(iC) = ycoords(chanMapIdx);
end