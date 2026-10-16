function L = LoadIntanLfp(fname)
% Loads a single LFP
% 
% USAGE
%
%   L = LoadIntanLfp(fname);
%
% INPUT
%   fname - filename of the .lfp file
%
% OUTPUT
%   L - vector with the LFP
%
% Apr 2017
%   Updated 2018-01-23 to use int16 format
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

sz = dir(fname);
fid = fopen(fname, 'r');
if fid==-1 
    error(['Could not open file ' fname '. Does it exist?'])
end
L = fread(fid, sz.bytes/2, 'int16'); %read LFP vector as 2-byte int16
fclose(fid);
L = double(L * 0.195); %convert to microvolts

end
