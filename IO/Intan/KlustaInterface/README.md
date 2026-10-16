# Klusta for Intan Data

Matlab and C code to pipe Intan data through 
[Klusta](http://klusta.readthedocs.io), which detects spikes, extracts PCA
features, and clusters based on those features.  Saves .spikes and .clu
files for each sensor from the output of Klusta.


## Setup

Klusta is written in Python, so if in Windows first ensure you have the 
Python package manager [Anaconda](https://www.anaconda.com/download/)
installed.

You also need Klusta installed.  See the 
[installation instructions](https://github.com/kwikteam/klusta/#quick-install-guide).

Add the `KlustaInterface` directory and all subfolders to your MATLAB path.


## Run Klusta on Raw Intan data

See the `KlustaInterface/BatchKlustaIntan.m` script for an 
example, or edit it to use it directly.  
Basically, to run Klusta on your raw Intan data and save
.spikes and .clu files, run:

```Matlab
>> dirIn = 'Path/to/your/RAW/intan/data/Rrrr-yyyy-mm-dd';
>> dirOut = 'Path/where/you/want/your/PROCESSED/data/Rrrr-yyyy-mm-dd';
>> fpath = 'Path/to/store/intermediary/klusta/files';
>> data_fname = 'Path/to/store/raw/klusta/file.dat';
>> chanMap = 'Path/to/your/rats/Rrrr_channel_map_TT.txt';
>> prm_template = 'KlustaParametersTemplateFilename.prm';
>> prb_file = 'KlustaProbeFile.prb';
>> sensor = 'TT'; %type of sensor you want to process (TT or Si)
>> RunKlustaIntan(dirIn, dirOut, fpath, data_fname, chanMap, ...
    prm_template, prb_file, sensor);
```

This will save a .spikes file and a .clu file for each sensor. 
The .spikes file contains extracted spike waveforms.  
To load the spike times and waveforms
from a .spikes file into Matlab, use 

```Matlab
>> [T, WV] = LoadIntanSpikes('Path/to/spikesfile.spikes');
```


## Channel Maps

Rat-specific channel maps should be stored in the processed data directory
for each rat: `DATA_PROCESSED/Rrrr/Rrrr_channel_map_SS.txt`, where
`SS` is the sensor string (e.g. TT or Si). See
`KlustaInterface/channel-maps/Rrrr_channel_map_TT.txt` for an example.


------

Brendan Hasz

haszx010@umn.edu

Dec 2017

David Redish Lab, University of Minnesota, Twin Cities


