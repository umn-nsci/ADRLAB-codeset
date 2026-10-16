function T = LoadIntanLfpTime(fname)
% Loads an LFP time file for Intan LFP data
% 
% USAGE
%
%   L = LoadIntanLfpTime(fname);
%
% INPUT
%   fname - filename of the LFP time file
%
% OUTPUT
%   T - vector with the times of each LFP sample
%
% Jan 2018
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

sz = dir(fname);
fid = fopen(fname, 'r'); 
if fid==-1 
    error(['Could not open file ' fname '. Does it exist?'])
end
T = fread(fid, sz.bytes/8, 'double'); %read time vector as 8-byte doubles
fclose(fid);

end
