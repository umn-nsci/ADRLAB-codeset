function [ReferenceType] = extractRefTypeFromChannelMap(chanMap)
% Load the channel map and extract the Reference Type Field
%
% USAGE
%   [referenceType] = extractRefTypeFromChannelMap(chanMap);
%
% INPUT
%   chanMap - filename of the channel map to load
%
% OUTPUT
%   ReferenceType - Type of differential referencing to perfom on the data
%
%         Potential Options:
%         'None' - Do no referencing, data remains unchanged

%         'Median_Selection' - Median subtraction of only channels used in
%         output file if taken as a selection of full recording (onyl applicable for singleFile
%         format)
%         'Mean_Selection' - Mean subtraction, only selected channels

%         'Median_All' - Median subtraction of all channels in the
%         recording (Or all collected channels in the case of one file per
%         channel)
%         'Mean_All' - Mean subtraction of all channels

%         '##' - Identifes a particular channel number (as a string) to be used as the differential refence
% 

% June 2019
% Geoffrey W Diehl
% gdiehl@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

% Load the channel map variables from text file
eval(fileread(chanMap));

% Check if port exists
if exist('ReferenceType', 'var')~=1
    ReferenceType = 'None';
end

end