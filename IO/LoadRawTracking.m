function [vt] = LoadRawTracking(trackingFname)
% Load position tracking from raw tab-separated data file.
%
% USAGE
%   [x, y, t, f] = LoadRawTracking(trackingFname)
%
% INPUT
%   trackingFname - filename of tab-separated tracking file (F T X Y)
%
% OUTPUT
%   vt - video tracking object with fields
%       .x - tsd of x position
%       .y - tsd of y position
%       .frames - tsd of frame # in video file
%
% Feb 2017
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

t = []; x = []; y = []; f = [];

% Read the file
fid = fopen(trackingFname);
tline = fgetl(fid); %discard 1st line
tline = fgetl(fid);
while ischar(tline) %read each line in the file
    [a, b, c, d] = strread(tline);
    f = [f; a];
    t = [t; b];
    x = [x; c];
    y = [y; -d]; %flip y
    tline = fgetl(fid); 
end
fclose(fid);

% Make vt structure with tsd objects
vt.x = tsd(t,x);
vt.y = tsd(t,y);
vt.frames = tsd(t,f);

end