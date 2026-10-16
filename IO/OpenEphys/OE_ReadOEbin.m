function [J, fd] = OE_ReadOEbin(fn)

% J = OE_ReadOEbin(fn)
% if fn is a file, then reads that.  If fn is a directory, uses Findfile to find "structure.oebin".
arguments
    fn = pwd;    
end

if exist(fn, "dir")
    fn = FindFile("structure.oebin", StartingDirectory=fn, CheckSubdirs=true, ZeroFilesOK=true);    
end
if ~exist(fn, "file")
    fprintf("Cannot find structure.oebin.\n");
    J = []; fd = [];
    return;
end

fID = fopen(fn, 'rt');
assert(fID);
raw = fread(fID, inf, 'char');
str = char(raw');
fclose(fID); 

J = jsondecode(str);
fd = fileparts(fn);
