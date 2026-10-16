% BatchKlustaIntan.m
%
% Runs Klusta on multiple days, writes .spikes and .clu files.
%
% Data directories should look like this:
%
%   pathIn\
%       R###\
%           R###-YYYY-MM-DD\
%               raw-intan-files.dat
%               ...
%
%   pathOut\
%       R###\
%           R###_channel_map_TT.txt ( or R###_channel_map_Si.txt )
%           R###-YYYY-MM-DD\
%               sd file, video tracking, keys files, etc...
%               will write .spikes and .clu files here
%
% Dec 2017
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities


%% Settings to run Klusta

% Input and output data directories
pathIn = 'F:\Data\Raw';
pathOut = 'F:\Data\Processed';

% Sensors to process
%sensors = {'TT', 'Si'}; %do both TTs and probes for all days
sensors = {'TT'};

% Settings and probe filenames
params_template_file = '24TT.prm';
probe_file = '24TT.prb';

% List of Rat/Days to process
ssns = {...
    'R334-2016-01-29' ...
    };


%% Run Klusta on each day and sensor
for iD = 1:length(ssns)
    ssn = ssns{iD};
    for iS = 1:length(sensors)
        sensor = sensors{iS};
        
        fprintf('\n\nRunning Klusta on %s %s...\n', ssn, sensor)
        
        % Get file/path names
        rat = ssn(1:4);
        dirIn = [pathIn filesep rat filesep ssn];
        dirOut = [pathOut filesep rat filesep ssn];
        fpath = [dirOut filesep 'Klusta-' sensor];
        data_fname = [ssn '-KlustaRaw-' sensor '.dat'];
        chanMap_fname = [pathOut filesep rat filesep rat '_channel_map_' sensor '.txt'];
        
        % Make output directory if it doesn't exist
        if ~exist(fpath, 'dir')
            mkdir(fpath);
        end

        % Run Klusta
        RunKlustaIntan(dirIn, dirOut, fpath, data_fname, chanMap_fname, ...
            params_template_file, probe_file, sensor);

    end
end

