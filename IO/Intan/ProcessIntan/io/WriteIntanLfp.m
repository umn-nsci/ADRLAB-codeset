function WriteIntanLfp(fname, L)
% Writes LFP data from a single channel to file
% 
% USAGE
%
%   WriteIntanLfp(fname, L);
%
% INPUT
%   fname - filename of the .lfp file
%   L - the LFP data (as a double in microvolts) to write to file
%
% OUTPUT
%   Writes the data in L to file with name fname.
%
% Jan 2018
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

% Convert to raw intan format (int16 w/ 0.195uV resolution)
L = int16(L/0.195);
    
% Write to file
fid = fopen(fname, 'w');
fwrite(fid, L, 'int16');
fclose(fid);

end
