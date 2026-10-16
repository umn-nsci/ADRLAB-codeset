function [T] = ReadTimeFile(timeFile)
% Reads a timestamp vector file

sz = dir(timeFile);
fid = fopen(timeFile, 'r');
if fid==-1 
    error(['Could not open file ' timeFile '. Does it exist?'])
end
T = fread(fid, sz.bytes/8, 'double'); %read time vector as 8-byte doubles
fclose(fid);

end