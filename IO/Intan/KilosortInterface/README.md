# Kilosort Interface for Intan Data

Matlab and C code to pipe Intan data through 
[Kilosort](https://github.com/cortex-lab/KiloSort), which detects and 
clusters spikes.  Saves .spikes and .clu
files for each sensor from the output of Kilosort.

The `IntanToKilosort` directory contains code to convert raw intan data
into a Kilosort-readable format, and run Kilosort on that data.
The `KilosorToMClust` directory contains code to convert Kilosort output
data to MClust-readable format.
Then `channel-maps` directory contains example channel maps.


## Setup for KiloSort

### Installation

Download and install the following:

1) MATLAB 2017a
  * Need the Parallel Computing Toolbox (for mexcuda).
  * Older versions might work too?  This is just the version I’m using.
  * Versions <2016 probably won’t work though without a patch.
2) Microsoft visual studio 2015 
  * You can [download it here](https://my.visualstudio.com/Downloads?q=visual%20studio%20community%202015)
  * You have to make a Microsoft account and sign up for a Visual Studio Dev Essentials membership, otherwise you’re not able to download versions older than 2017
  * When installing, choose “Custom” type of installation
  * And make sure to check “Programming Languages -> Visual C++”
3) CUDA Toolkit 8.1
  * [Download from here](https://developer.nvidia.com/cuda-downloads)
  * Make sure to get version 8.1!
  * If the file you download is version 9, e.g. the file you download is cuda_9.0.176_windows.exe or something, make sure to [download version 8 here](https://developer.nvidia.com/cuda-80-ga2-download-archive)
4) Kilosort
  * Download as a .zip or clone from the [Kilosort GitHub](https://github.com/cortex-lab/KiloSort)
  * Name the folder `KiloSort-master`
5) npy-matlab
  * Download as a .zip or clone from the [npy-matlab GitHub](https://github.com/kwikteam/npy-matlab)
  * Name the folder `npy-matlab-master`


### Compilation

1) Open Matlab 2017a
2) Add the `KilosortInterface`, `KiloSort-master`, and `npy-matlab-master` folders and subfolders to your Matlab path.
3) Run 
```Matlab
>> mexcuda -setup
```
4) Select `Microsoft Visual C++ 2015 Professional (C)
5) Navigate into the KiloSort-master/CUDA directory and run
```Matlab
>> mexGPUall
```
  * You’ll probably get the following warning:
"Warning: The selected C++ compiler is not supported for CUDA compilation. Searching for a supported compiler. "
And that’s OK as long as it then says:
"Building with 'NVIDIA CUDA Compiler'".
  * If you get errors at this point see `KiloSort-masteer/Docs/readme_win_linux.txt`, which has some suggestions. And if that doesn’t help then  `¯\_(ツ)_/¯`


### Test

To test that Kilosort was correctly installed and compiled, 
they have a script which generates some test data and runs Kilosort on it.

First, test that matlab can work with the GPU at all by running the following 
command (it shouldn’t take more than 2 min to run and shouldn’t throw any errors. 
Again if it does see KiloSort-master/Docs/readme_win_linux.txt for suggestions)

```Matlab
>> gpuDevice(1);
```

Next edit the script which runs the Kilosort test to match your path.
1)  In Matlab, open `KiloSort-master/eMouse/master_eMouse.m`
2)  Change fpath to a directory where you would like to have the script store the test data (will be around 1.65 GB).
3)  On line 7, change the directory to the location of the `KiloSort-master` folder.
4)  On line 8, change the directory to the location of the `npy-matlab-master` folder 
5)  On line 9, change the directory to the location of the `eMouse` folder within the `KiloSort-master` folder.

Finally, run the script to test Kilosort by running (should take 2-5 min):

```Matlab
>> master_eMouse
```

## Setup for Phy

[Phy](https://github.com/kwikteam/phy) is a Python program for manually 
correcting Kilosort clusters.  It's written in Python so if on Windows
you'll need [Anaconda](https://www.anaconda.com/download/) installed.
To install Phy, 

1) Install Anaconda
  * Download and install [the most recent version of anaconda](https://www.anaconda.com/download/).  It should work, but I haven't tried it.
  * If it doesn't work, I used [Anaconda 4.2.0 w/ Python 3.5.2](https://repo.continuum.io/archive/)
2) Download Phy as a .zip or clone from the [Phy GitHub](https://github.com/kwikteam/phy)
3) make a Phy environment from within Anaconda
  * Open an Anaconda Prompt
  * Navigate to the directory where you downloaded Phy
  * Run the following commands at the prompt:
```
$ conda env create -n phy
$ activate phy
$ pip install phy phycontrib
```


## Setup for MClust + ADRLAB code

1) Compile `SpikeFilter.c` by navigating in Matlab to the `KilosortInterface/KilosortToMClust` directory and running 
```Matlab
>> mex SpikeFilter.c
```
2) Add the KilosortInterface, KiloSort-master, and npy-matlab-master directories to your Matlab path

Then to run KiloSort on your data,
1) Make a channel map for your rat (see next section)
2) Open the `KilosortInterface/BatchKiloSort.m` script and
  * Set your raw data directory (pathIn),
  * Set your output data directory (pathOut), 
  * Set what sensors you want to run KiloSort on (Si, TT, etc), 
  * Fill in the list of SSNs you want to run KiloSort on.


## Sorting Intan Tetrode data w/ Kilosort, Phy, and MClust

### Run KiloSort on Tetrode data

First make sure you have the correct channel map for your rat.  
See the “ADRLAB Channel Map File Format” section below, 
Also example channel maps in the `KilosortInterface/channel-maps` folder.
Save your rat’s channel map as
`Path/To/PromotedDataDir/R###/R###_channel_map_<sensor>.txt`,
where <sensor> can be TT, Si, etc.

In Matlab, run KiloSort on the raw Intan data with:
```Matlab
>> RunKiloSort(‘Path/To/RawIntanData’, ‘Path/To/OutputDataDir’, ...
    ‘Path/To/OutputDataDir/R###-YYYY-MM-DD-KilosortRaw-TT.dat’, ...
    ‘Path/To/R###_channel_map_TT.txt’, ...
    ‘Path/To/KilosortConfigFile_TT.m’);
```

See KilosortInterface/IntanToKilosort/Kilosort_script.m for an example.  
This script also allows you to easily run Kilosort on multiple days/sensors.  
Be sure to use the Kilosort config file for tetrodes, not for Si probes.  
This will take an hour or so to run.


### Use Phy to sort clusters into cells and noise

1) Open your data in Phy
  * Open an Anaconda Prompt
  * Navigate to the data directory for KiloSort-ed data.  If your data directory is in a different drive than your OS drive (e.g. it’s in D:\ or F:\ or something instead of C:\), then at the command prompt, type the letter of the drive followed by a semicolon, e.g.: `F:`.
  * At the prompt, run:
```
$ activate phy
$ phy template-gui params.py
```
2) Mark clusters as either 'good', 'noise', or 'multiunit activity'.
  * Select clusters in the ClusterView panel (upper left). 
  * Work your way through all the clusters, classifying them as either good (Alt-G) or noise (Alt-N) or multi-unit activity (Alt-M).
  * I usually first work through all the clusters and either mark as noise (Alt-N) or don’t mark and move on to the next one (down arrow).  Then I go back and do the merge/tosses.  For each cluster, you can:
    * View the waveform in the WaveformView panel.  
    * Zoom/scale w/ right mouse button + click+drag.
    * Toggle showing several example waveforms and the average waveform with the ‘w’ key.
    * Compare to other clusters by selecting clusters in the SimilarityView panel (sorted by clusters which are most similar to the one you’ve selected in the ClusterView panel).
    * Press the spacebar to move to the next-most similar cluster
    * If the cluster you’re currently on is cut off (small peaks in the WaveformView window, and you should be able to see if there is a cutoff in what should be gaussian distrubution of points in the FeatureTemplateView window), label it as “multiunit activity” by pressing Alt-m
    * Ensure the two waveforms look different (to ensure they are two separate cells)
    * Ensure the two clusters are not overlapping in the FeatureTemplateView or FeatureView windows.
    * Ensure the cross-correlogram between the two clusters doesn’t have a huge valley @ 0 (which indicates the two clusters may be the same cell)
    * If it looks like they’re two different cells, move on to the next-most similar cluster by hitting spacebar again
    * Merge clusters which appear to be the same unit by pressing the ‘g’ key.  This will merge the cluster you have selected in the ClusterView panel and the cluster you have selected in the SimilarityView window.
    * Split clusters in either the FeatureTemplateView or FeatureView panels by Ctrl-clicking around the points you want to separate, then pressing the ‘k’ key.
    * When it finally looks good and there are no similar clusters to merge (I usually go through all the clusters down to similarity 0.5), mark it as good with Alt-g.  Phy should automatically move on to the next non-noise cluster.
3) Save the cluster markings by going to `Clustering` -> `Save`

For more info see the [full Phy documentation](http://phy-contrib.readthedocs.io/en/latest/template-gui/).

TraceView Hotkeys:
 * Alt+DownArrow - shrink the waveforms on the Y axis (might need to use this)
 * Alt+LeftArrow - move viewing window left in the recording
 * Alt+RightArrow - move viewing window right in the recording

### Save .spikes and .clu files from Kilosort and Phy output

To save spike times and waveforms (.spikes) and what cluster they belong to (.clu), in Matlab run:

```Matlab
>> ExtractSpikesFromKilosort(...
    ‘Path/To/OutputDataDir/R###-YYYY-MM-DD-KilosortRaw-TT.dat’, …
    ‘Path/To/RawIntanData’, …
    ‘Path/To/OutputDataDir’, ... 
    ‘Path/To/chanMap.txt’);
```

See `KilosortInterface/BatchKiloSort.m` for an example.  This could take an hour or two to run.

### Manually adjust clusters and save .t files from MClust

To manually adjust the clusters found by Kilosort, add the MClust directory to your path, then open MClust by running in Matlab:

```Matlab
>> MClust
```

Load the spikes and clusters by:
1) Select “LoadIntanSpikes” from the drop-down box in the upper left of the MClust window
2) Click the “Create/Load FD files” checkbox
3) Select and open the .spikes file for the tetrode you want to load
4) Click the green “Select from KKwik” button
5) Select and open the corresponding .clu file for the tetrode you want to load
6) Toggle the keep/toss button for each cluster depending on whether you want to include it
7) Click “Exit (Export)”

Click the green “ManualCut” button to touch up the clusters if desired.


## Sorting Intan Si Probe data w/ Kilosort + Phy

### Run Kilosort on Si Probe data

First make sure you have the correct channel map for your rat.  
See the “ADRLAB Channel Map File Format” section below, and example 
channel maps in the `KilosortInterface/channel-maps` folder.

In Matlab, run Kilosort on the raw Intan data with:

```Matlab
>> RunKiloSort(‘Path/To/RawIntanData’, ‘Path/To/OutputDataDir’, ...
    ‘Path/To/OutputDataDir/R###-YYYY-MM-DD-KilosortRaw-32Si.dat’, ...
    ‘Path/To/channel_map_32Si.txt’, ...
    ‘Path/To/KilosortConfigFile_32Si.m’);
```

See `KilosortInterface/BatchKiloSort.m` for an example.  
Be sure to use the Kilosort config file and channel map for Si probes, 
not for tetrodes.  This could take an hour or so to run.


### Use Phy to refine clusters

Use Phy in the same way as described above in the Tetrodes section.

Again, for more details refer to [the full Phy documentation](http://phy-contrib.readthedocs.io/en/latest/template-gui/).


### Save .t files from Kilosort/Phy output

After sorting/merging/splitting the clusters from the silicon probe in Phy, write the spike times from each cluster to a .t file by running the following in Matlab:

```Matlab
>> SaveSpikeTimesFromKilosort(‘Path/To/RawIntanData’, ‘Path/To/OutputDataDir’);
```

Now you can load the spike times from the Si probe with the LoadSpikes function.



# File Formats

## ADRLAB Channel Map File Format

A matlab code file (can be saved as .txt or .m) which stores the mapping 
from Intan port/channels to TT (or Si Probe) numbers.  Below, a “sensor” 
refers to a recording device with multiple channels (e.g. a single tetrode 
is a sensor, or one shank of a silicon probe is a sensor).  The file 
specifies the following variables:

  * fs - sampling frequency in Hz (scalar)
  * channel_map - Mapping from tetrodes/sensors to Intan channels, such that if you want data for TT t, chan c, get amp-{port(t,c)}-{channel_map(t,c)}.dat (Nsensors-by-NchannelsPerSensor array)
  * port - Mapping from tetrodes/sensors to Intan ports, such that if you want data for TT t, chan c, get amp-{port(t,c)}-{channel_map(t,c)}.dat (Nsensors-by-NchannelsPerSensor array of chars)
  * sensor - Sensor id for each channel (Nsensors-by-NchannelsPerSensor array)
  * headstage - (optional) Mapping from sensors to which headstage they were recorded on (Nsensors-by-NchannelsPerSensor array)
  * xcoords - X-coordinates of each recording site (Nsensors-by-NchannelsPerSensor array)
  * ycoords - Y-coordinates of each recording site (Nsensors-by-NchannelsPerSensor array)
  * connected - boolean array specifying what channels were not dead.  Channels which were dead should have connected(thatChannel)=false. (Nsensors-by-NchannelsPerSensor array)


Example channel map file: 

```
--------------------------------------------------------------------------
% Sampling frequency
fs = 30000; %30kHz

% Mapping from tetrodes to Intan channels
% So if you want data for TT t, chan c, 
% get amp-port(t,c)-channel_map(t,c).dat
channel_map = [ ... 
    24 25 26 27; ...% TT 1 (1.1  1.2  1.3  1.4)  PORT A (HS 1)
    28 29 30 31; ...% TT 2
    ...
    47 46 45 44; ...% TT 23
    43 42 41 40];   % TT 24
    
% Intan port for each channel
port = [ ...
    'A' 'A' 'A' 'A'; ... % TT 1
    ...
    'B' 'B' 'B' 'B'];    % TT 24
    
% What sensor (shank or Tetrode) each channel belongs to
sensor = ones(24,4).*(1:24)';

% Headstage of each channel
headstage = [ones(8,4); 2*ones(8,4); 3*ones(8,4)]; 

% Channel positions
xcoords = zeros(24,4);
ycoords = ones(24,4).*(1:24)';  
ycoords = ycoords + repmat(0.025*[-1 0 1 2], 24, 1);

% Non-dead channels
connected = true(size(channel_map)); %default is none are dead
connected(15:17,:) = false; %TT15-17 were dead
--------------------------------------------------------------------------
```


## ADRLAB Spikes File Format for Intan system (.spikes)

Stores spike times and waveforms from Intan recordings in a binary file with the following format:

Note: “double” means float64

```
-------------------------------------
uint32 - Number of spikes
uint16 - Number of channels
uint16 - Number of samples per spike (length of spike waveform window)
double - spike1 time
...
double - spikeN time
int16 - spike1 channel1 sample1
int16 - spike1 channel1 sample2
...
int16 - spike1 channel1 sampleN
int16 - spike1 channel2 sample1
...
int16 - spike1 channelN sampleN
int16 - spike2 channel1 sample1
...
int16 - spikeN channelN sampleN
-------------------------------------
```


## ADRLAB Good + Noise Spikes File Format for Intan system (.dat)

Stores spike waveforms from Intan recordings and whether those spikes are 
“good” or “noise” in a binary file.  The hope is to use this to train a 
noise vs non-noise classifier.  Follows the following format:

```
-------------------------------------
uint32 - Number of spikes
uint16 - Number of channels
uint16 - Number of samples per spike (length of spike waveform window)
uint8 - spike1 good (1) or noise (0)
...
uint8 - spikeN good (1) or noise (0)
int16 - spike1 channel1 sample1
int16 - spike1 channel1 sample2
...
int16 - spike1 channel1 sampleN
int16 - spike1 channel2 sample1
...
int16 - spike1 channelN sampleN
int16 - spike2 channel1 sample1
...
int16 - spikeN channelN sampleN
-------------------------------------
```


## ADRLAB Spike Time File Format (.t)

Stores spike times for a single cell.  A binary file containing just uint32s, each of which is the time (in 10s of microseconds) of a spike.  

```
-------------------------------------
uint32 - (Time of spike 1 in seconds) * 10000
uint32 - (Time of spike 2 in seconds) * 10000
...
uint32 - (Time of spike N in seconds) * 10000
-------------------------------------
```


------

Brendan Hasz

haszx010@umn.edu

Dec 2017

David Redish Lab, University of Minnesota, Twin Cities


