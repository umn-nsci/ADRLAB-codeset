function [S] = LoadIntanRaw(fn, options)
% Read data in from Intan time.dat file.  
%
% INPUTS
%   fname - filename of the intan time.dat file to read
%
% OUTPUTS
%   T - the vector containing the continuously sampled data (if a cell
%   array was passed will return a cell array of vectors)
%
% Brendan Hasz
% haszx010@umn.edu
% Updated Jan 2016
% David Redish Lab, Univeristy of Minnesota Twin Cities
%
% ADR 2025-01 Added option to return precision defaults as single

arguments
    fn
    
    options.precision = 'double';  % double, int16 (int16 does not convert to uV)
    options.uV_conversion = 0.195;
end

% Load multiple files?
if iscell(fn) 
    if length(fn) > 1 % Were we passed multiple folders?
        S = cell(length(fn), 1); %return a cell of vectors
        for i = 1:length(fn) %do it for each input day
            S{i} = LoadIntanRaw(fn{i});
        end
        return; %and return now
    elseif length(fn) == 1 %one-element cell array
        fn = fn{1}; %get that element
    else
        error('Empty cell array passed to LoadIntanRaw')
    end
end

% Read in the file
fid = fopen(fn, 'r');
if fid==-1 
    error(['Could not open file ' fn '. Does it exist?'])
end
sz = dir(fn);
S = fread(fid, sz.bytes/2, 'int16'); %Read in the data as int16s
fclose(fid); %close the file
switch options.precision
    case 'int16'
       S = int16(S);
    case 'double'
        S = S * options.uV_conversion; % convert to microvolts
    case 'single'
       S = single(S) * options.uV_conversion; %convert to microvolts
    otherwise
        error('Unknown precision parameter');
end