% Example script to extract Spikes from KiloSort output and put into MClust
% .spikes file.

% Filename of the raw data file which was fed to Kilosort
rawFname = 'F:\Data\TestPromoted\R334_Kilosorted\R334-2016-01-29\KiloSort-TT\R334-2016-01-29-KilosortRaw-TT.dat';

% Path containing the DIN .dat files (with the timestamp information)
timePath = 'F:\Data\PrePromoted\R334\R334-2016-01-29';

% Path containing Kilosort output .npy files
fpathIn = 'F:\Data\TestPromoted\R334_Kilosorted\R334-2016-01-29\KiloSort-TT';

% Path to write output .spikes and .clu files to
fpath = 'F:\Data\TestPromoted\R334_Kilosorted\R334-2016-01-29';

% Filename of the channel map to use
chanMapFname = 'F:\Data\TestPromoted\R334_Kilosorted\R334_channel_map_TT.txt';

% Extract the spikes and save .spikes and .clu files
% (this could take 2-3 hrs)
ExtractSpikesFromKilosort(rawFname,timePath,fpathIn,fpath,chanMapFname,...
    'CMR', false, ... don't do common median referencing
    'locut', 600, ... filter highpass cutoff
    'hicut', 7500, ... filter lowpass cutoff
    'window', 32, ... window size (number of samples to cut out per spike)
    'offset', 7, ... offset of beginning of window from spike detection point
    'FiltType', 'b'); % filter type ('b' for butterworth, 'r' for RC)

% Now you can load the spikes files into MClust (and the .clu files)
% First add LoadIntanSpikes.m to the MClust\LoadingEngines directory
% And add feature_Peak15to25.m to the MClust\Features directory