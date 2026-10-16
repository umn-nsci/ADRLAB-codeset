function [T0, T1] = LoadIntanLfpTime_startend(fname)
% Returns the start and end time from an LFP time file for Intan LFP data
% 
% USAGE
%
%   [T0,T1] = LoadIntanLfpTime(fname);
%
% INPUT
%   fname - filename of the LFP time file
%
% OUTPUT
%   T0 - start time
%   T1 - end time
%
% 2026-07-05 ADR

sz = dir(fname);
fid = fopen(fname, 'r'); 
if fid==-1 
    error(['Could not open file ' fname '. Does it exist?'])
end
fseek(fid, 0, "bof");
T0 = fread(fid, 1, "double");
fseek(fid, -8, "eof");
T1 = fread(fid, sz.bytes/8, 'double'); %read time vector as 8-byte doubles
fclose(fid);

if nargout == 1
    T0 = [T0 T1];
end
end
