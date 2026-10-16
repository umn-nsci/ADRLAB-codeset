function WriteLfpTimeFile_fromLfp(fd_out, SSN, timeFile, LfpExample, varargin)

% WriteLfpTimeFile_fromLfp(fd_out, SSN, timefile, LfpExample, varargin)
% 
% Reads an LfpExample file to get the length and then interpolates the timefile to the Lfp samples
% 
% INPUTS
%   fd_out : directory writing to
%   timefile : time_aligned.dat
%   LfpExample : one of the Lfp files
% 
% ADR 2025-09

% need different timeFile load functions if have aligned or unaligned data
if contains(timeFile, 'aligned')
    timeFile_load_function = @ReadTimeFile;
else
    timeFile_load_function = @(tf) LoadIntanTime(tf, intan_fs);
end

process_varargin(varargin);

assert(exist(fd_out, "dir"));
assert(exist(timeFile, "file"));
assert(exist(LfpExample, "file"));

% read LFP
D = LoadIntanLfp(LfpExample);

% Read time file
T = timeFile_load_function(timeFile);

% Find times of LFP samples
xl = linspace(1, length(T), length(D)); %noninteger indexes to sample time
Tl = interp1(1:length(T), T, xl); %interpolate samples

% Write LFP time aligned
fileNameOut = fullfile(fd_out, [SSN '-LFPTime.dat']);
fid = fopen(fileNameOut, 'w');
fwrite(fid, Tl, 'double');
fclose(fid);
end