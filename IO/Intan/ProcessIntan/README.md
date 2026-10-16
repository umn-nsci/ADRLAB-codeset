# Intan Data Processing Code

Matlab and C code to extract spikes and LFPs from raw Intan data.


## Setup

Add the `ProcessIntan` directory and all subfolders to your MATLAB path.


## Process Intan data

See the `ProcessIntan/processing/BatchProcessIntanData.m` script for an 
example.  Basically, to extract LFP data and spikes for a single session, 
you can run:

```Matlab
>> dirIn = 'Path/to/your/RAW/data/Rrrr-yyyy-mm-dd';
>> dirOut = 'Path/where/you/want/your/PROCESSED/data/Rrrr-yyyy-mm-dd';
>> chanMap = 'Path/to/your/rats/Rrrr_channel_map_TT.txt';
>> sensor = 'TT'; %type of sensor you want to process (TT or Si)
>> ProcessIntanData(dirIn, dirOut, chanMap, sensor);
```

This will save a .spikes file and an .lfp file for each sensor, along with 
a file containing the times of the LFP samples.  The .spikes file 
contains extracted spike waveforms.  To load the spike times and waveforms
from a .spikes file into Matlab, use 

```Matlab
>> [T, WV] = LoadIntanSpikes('Path/to/spikesfile.spikes');
```



## Channel Maps

Rat-specific channel maps should be stored in the processed data directory
for each rat: `DATA_PROCESSED/Rrrr/Rrrr_channel_map_SS.txt`, where
`SS` is the sensor string (e.g. TT or Si).


## Sharp Wave Viewer

The sharp wave viewer calculates SWR-band power (and also theta power), 
and plots the LFP across all channels bandpassed for sharp waves.

To use the sharp wave viewer, either navigate to the directory containing
processed intan data (.lfp and .spikes files) and run

```Matlab
>> SwrViewer;
```

or, from any directory, run

```Matlab
>> SwrViewer(ProcessedDataDirectoryName);
```

or if you want to detect sharp waves on a different sensor (default is TT),
for example silicon probes, also pass the sensor id string:

```Matlab
>> SwrViewer(ProcessedDataDirectoryName, 'Si');
```


## Spike viewer

The spike viewer plots spike peaks on each channel against each other
given processed data.

To use the spike viewer, either navigate to the directory containing 
processed intan data (.lfp and .spikes files) and run

```Matlab
>> SpikeViewer;
```

or if you want to use a specific range of indexes for the peak calculation,
pass a vector of those indexes:

```Matlab
>> peakInds = 6:11;
>> SpikeViewer(peakInds);
```

To run the spike viewer from any directory, run

```Matlab
>> SpikeViewer(ProcessedDataDirectoryName);
```

and again you can additionally pass the indexes for peak calculation:

```Matlab
>> peakInds = 6:11;
>> SpikeViewer(InputDirectoryName, peakInds);
```

------

Brendan Hasz

haszx010@umn.edu

May 2017, updated Nov 2017

David Redish Lab, University of Minnesota, Twin Cities


