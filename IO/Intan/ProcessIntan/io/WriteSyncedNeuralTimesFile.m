function WriteSyncedNeuralTimesFile(clkFname, dataFname, TSname, GetTime, varargin)
% Writes a file containing the matlab-time synced time vector for the 
% Intan neural data
% 
% USAGE
%
%   WriteSyncedNeuralTimesFile(clkFname, dataFname, TSname, ...
%       'OptArgName', OptArgValue);
%
% INPUT
%   clkFname - Intan DIN (digital input) file w/ clock signal
%   dataFname - Intan DIN (digital input) file w/ data signal
%   TSname - filename to write the aligned times to
%   GetTime - whether or not to attempt to use aligned time
%
% OPTIONAL INPUT
%   fs - sampling frequency in Hz (default = 30000)
%
% Nov 2017
%   Updated Jan 2018 to include fs
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

% Optional inputs
fs = 30000;
process_varargin(varargin);

% Get aligned time vector from timestamps
if exist(clkFname, 'file')==2 && exist(dataFname, 'file')==2 && GetTime %timestamps?
    %T = GenerateSyncedNeuralTimes(clkFname, dataFname, 'fs', fs); % get time from em
    T  = new_GenerateSyncedNeuralTimes(clkFname, dataFname, 'fs', fs);
else %otherwise just use default Intan time
    warning('NO TIMESTAMPS FOUND. Using default intan time. YOU WILL NOT BE ABLE TO SYNC TRACKING AND NEURAL DATA!  Hit any key to continue if this is OK.');
    pause;
    inds = strfind(clkFname, filesep);
    dirIn = clkFname(1:inds(end)-1);
    Tname = [dirIn filesep 'time.dat']; %filename for time
    T = LoadIntanTime(Tname, fs);
end

%Write the aligned times to file
fid = fopen(TSname, 'wb');
fwrite(fid, T, 'double'); %write time vector
fclose(fid);

end