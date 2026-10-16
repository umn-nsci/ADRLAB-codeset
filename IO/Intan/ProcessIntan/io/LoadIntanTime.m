function [T] = LoadIntanTime(fileName, fs)
% Read data in from Intan time.dat file.  
%
% INPUTS
%   fname - filename of the intan time.dat file to read
%   fs - sampling rate
%
% OUTPUTS
%   T - the vector containing the Intan time in seconds.
%
% Brendan Hasz
% haszx010@umn.edu
% Sep 2017
% David Redish Lab, Univeristy of Minnesota Twin Cities

fid = fopen(fileName, 'rb');
if fid==-1 
    error(['Could not open file ' fileName '. Does it exist?'])
end
sz = dir(fileName);
T = fread(fid, sz.bytes/4, 'int32');
fclose(fid); %close the file
T = double(T)/fs;

end