function [OriginalChannelList,OriginalChannelsActive] = extractOrigCountsFromChannelMap(chanMap)
% Load the channel map and extract the Reference Type Field
%
% USAGE
%   [OriginalChannelList,OriginalChannelsActive] = extractOrigCountsFromChannelMap(chanMap);
%
% INPUT
%   chanMap - filename of the channel map to load
%
% OUTPUT
%   OriginalChannelList - Channel listing from the original raw .dat file
%   OriginalChannelsActive - Which of the channels were active
% 

% June 2019
% Geoffrey W Diehl
% gdiehl@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

% Load the channel map variables from text file
eval(fileread(chanMap));

% Check if port exists
if exist('OriginalChannelList', 'var')~=1
    error('Need to list original counts in channel map')
end

end