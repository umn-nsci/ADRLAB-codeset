function J = Read_JSON_Channel_Map(fn)

% J = Read_JSON_Channel_Map(fn)
% 
% reads a file (assumes is JSON format) and puts it into a structure.
%
% ADR 2024

fID = fopen(fn, 'rt');
assert(fID);
raw = fread(fID, inf, 'char');
str = char(raw');
fclose(fID); 

J = jsondecode(str);

J.xcoords = J.geometry(:,1)';
J.ycoords = J.geometry(:,2)';

