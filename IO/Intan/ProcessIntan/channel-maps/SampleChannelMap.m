

% Sample Channel Map 
%
% The mapping from Intan port/channels to TT/Si numbers

% NOTE: Lab Revamp/Standardization of channel mapping conventions on Nov 12
% 2020. As of that date all entries are a single linear vector with intan
% channels listed sequentially and all subsequent entries (sensor, lfpNum,
% xy loc) corresponding to that sequence/idx.

%%% Provided input are an example from a single linear 64 ch H3 probe (GWD)

%%% Upon completion of your channel map save the file (named for your rat)
%%% and convert the extension to a .txt file (Can also remove any
%%% notes/comments that are not relevent for your situation, though KEEP the
%%% worksheet at the bottom)

% NOTE: Update to channel naming in summer 2022. Implemented in channel
% maps and across processing code by GWD in Aug 2022.
% % % Si indicates Silicon probe.  The letter indicates the probe it is from.
% % % Letters do not have to be in order, but need to uniquely identify the
% % % probe.  Numbers indicate the shank of the probe.  If you cannot identify
% % % or do not have the info to identify or have old code that did not
% % % identify the shank, silicon probe data can be named SiAA.  The repeated
% % % letter indicates that it comes from an unknown shank.  Do not indicate an
% % % unknown shank as "1".

%% Sampling

% Sampling frequency - What was sampling frequency of the intan data
fs = 30000; %30kHz

%% DBC_Probe - Is the probe from DBC (Diagnostic BioChips); circa Summer 2023
% The DBC Probes have the chip on the probe meaning that the below worksheet
% to translate from probe channels to intan channels does not work. 
% NOTE THIS MEANS THAT YOU WILL NEED TO FIGURE OUT YOURSELF HOW TO DO THIS 
% TRANSLATION.
% A DBC Probe will not go through the shorting checks because it by
% definintion cant pass those checks.
DBC_Probe = false;

%% Intan file names - Orignal Recorded Data

% Together yield the original intan file name; or index (offset by 1) in
% the case of single file formatting.

% eg. PortXX_ChanYY whereby XX == port and YY == channel_map
% eg. fullData(XX,:) whereby XX == channel_map+1 for single file format

% Listing of Intan Channel numbers - Sequential listing of all of the intan
% channels handled by this channel map (1xN vector; sequential). Note the
% first intan channel is 0 (even for single file format).

% NOTE: If using single file format and multiple channel maps, the numbers
% for the second/third/etc. probe should continue numerically from previous
% channel maps. i.e. in this example a second channel map will have
% channels 0, 1, 2 listed as 64, 65, 66
channel_map = 0:63;

% Intan port for each channel - The port name for each intan channel. These
% should correspond to the above channel numbers. (Unused in sinlge file
% format, instead channel map numbers must continue across channel
% maps/probes)
port = repmat('A', 1, 64); % 

%Valid channels - Which Intan channels would you like to include in
%subsequent analysis (convert to false to exclude dead channels). NOTE
%these exist in raw data and in the channel map but are ignored by
%Kilosort2, spikeExtractions for TTs/MClust, and LFP writing. When in doubt
%include all of your channels so as to keep resultant data files the full
%channel count length. Removing can be valuable in the event that data were
%not recorded originally (the files dont exist so dont try to call them) or
%where there was HUGE amounts of noise that would contaminate everything.
connected = true(1,64);


% Headstage of each channel - Which headstage was each channel recorded on.
% This would be mirror to port (numeric vs string) in cases where each port
% is a single headstage. Pretty sure this is a legacy field that is no
% longer used
headstage = ones(1,64); 


%%

%%%%%%%%%%%%%%%%
% NOTE: From here on data correspond to probe/TT location and thus require
% conversion from Intan mapping. See below worksheet for this conversion
% and then copy/paste the sorted values into 'probeLetter' 'sensor' 'sensorChan'
% 'xcoords' 'ycoords'. NOTE that the provided examples do not directly
% copy/paste from the worksheet output (same results, different format).

% ALL data should be following these same set of indexes. i.e. WF channel
% idx corresponds to the respective file naming idx. Sensor idx corresponds
% to channel idx, corresponds to 'port' idx
%%%%%%%%%%%%%%%%


%% File names for processed data - Post Processed Data

% Note Lab conventions updated Summer 2022. Updates performed by GWD Aug
% 2022

% % % Si indicates Silicon probe.  The letter indicates the probe it is from.
% % % Letters do not have to be in order, but need to uniquely identify the
% % % probe.  Numbers indicate the shank of the probe.  If you cannot identify
% % % or do not have the info to identify or have old code that did not
% % % identify the shank, silicon probe data can be named SiAA.  The repeated
% % % letter indicates that it comes from an unknown shank.  Do not indicate an
% % % unknown shank as "1".

% LFP: Si(probeLetter)(sensor)_(sensorChan)  e.g. SiA1_01.lfp, SiC1_10.lfp
% Units: Si(probeLetter)(sensor)_(unitNumber) e.g. SiA1_01.t, SiC1_10.t, SiA1_01._t
% .t and ._t will be counted sequentially w/ ._t count picking up after all of the valid .t units
% Units will be counted for each shank(sensor) independently

% What letter do we want to use for the output file names
probeLetter = repmat('A', 1, 64);

% What shank each channel belongs to - Corresponding to the above Intan
% files, which probe shank/TT did each channel belong to. Note that with
% the new naming convention these need to be unique WITHIN a probe but can
% be repeated ACROSS probes (SiA1 and SiB1 would be the first shanks of
% probes A and B).
sensor = ones(1,64);


% What channel number on the sensor would you like the processed data (LFP) to
% save to - This can either match the original intan file naming or be
% rearranged such that numbers follow inear progression within each shank.
% This example rearranges such that channel numbers run linearly along the
% shank. 
% NOTE: For units, sensor chan is not used but instead itterates
% through unit count
sensorChan = [25,26,29,21,32,18,31,7,10,8,13,5,12,2,15,3,28,41,19,22,...
    6,9,1,14,4,11,17,16,20,30,27,23,43,39,36,46,33,64,52,59,...
    49,62,54,57,35,38,44,40,63,51,60,50,61,53,58,56,47,55,48,34,...
    45,37,24,42];


%% XY location of each channel - Utalizing for Analysis Localization


% X-locations of sites - Horizontal
xcoords = zeros(1,64);

% Y-locations of sites - Vertical
ycoords = 20*[25,26,29,21,32,18,31,7,10,8,13,5,12,2,15,3,28,41,19,22,...
    6,9,1,14,4,11,17,16,20,30,27,23,43,39,36,46,33,64,52,59,...
    49,62,54,57,35,38,44,40,63,51,60,50,61,53,58,56,47,55,48,34,...
    45,37,24,42];


%% Referencing for Kilosort

% What kind of post-hoc referencing subtraction do you want to do in
% kilosort unit processing. Omission of this field defaults to 'None'.

% Annecdotal evidence suggests that with KilosortV2 this can have minmal effect
% as KilosortV2 does its own whitening procedure. Kilosort2 does have the
% options of Common Avg Ref (median) across channels using the ops.CAR in
% the settings file though this is not currently utalized (or an option??)
% (as of 11/12/2020).
ReferenceType = 'Median_Selection'; % Subtract off the median of the channels being extracted

%         Potential Options:
%    'None' - Do no referencing, data remains unchanged

%    'Median_Selection' - Median subtraction of only channels listed in the
%           channel map as a selection of full recording (only applicable for
%           singleFile format)
%    'Mean_Selection' - Mean subtraction, only selected channels

%    'Median_All' - Median subtraction of all channels in the
%         recording (single file format) or all channels listed in the
%         channel map (one file per chan format)
%    'Mean_All' - Mean subtraction of all channels

%    'XXX' - String corresponding to the particular index of the kilosort
%    grouped data you would like to reference off of e.g. '12' (Indx of all
%    channels for single file format; Indx of included channel map files
%    for one file per chan format)


%% Single file format parameters

% In the case of using single file format what were the channels in the
% full orignal file. Critical for approprietly determine data size in the
% original file
OriginalChannelList = 0:127;

% Of the above listed channels, were any of them inactivated (generally NOT
% a good idea) for the original, raw recording?? Overall this can lead to
% some really nasty indexing into the specific data that you want whereby
% your channel map must point to the channel INDEX rather than the channel
% name specifically (some channels will not exist). Current code can
% support this situation, so long as you are sure that you have indexed
% your channel map approprietly.
OriginalChannelsActive = true(1,128);



%%

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% Intan to Headstange to Omnetics to XY Worksheet

% Use this worksheet and the listed function to determine accurate mapping
% between Intan channel listing and corresponding probe channel info


%%% Map Intan channels to probe channels

% List the Intan channels
% What is the sequential number of the intan channels you are working with
% for this particular probe (should be sequential 0:nTotalChannels-1)
IntanChanNum =  0:63;

% Match the headstage and omnetics connectors - 
% %%%% CRITICAL STEP %%%%%
% Plugin on Headstage should match Plugin on Omnetics. This is improtant.
% Double check that you have done this step right. If you have, all good;
% If this is wrong, nothing will match.

% What is the sequential ordering of the intan channels on the headstage
% - Split here according to row or pins along the connector for ease
HeadStageIntanNum = [46,44,42,40,38,36,34,32,30,28,26,24,22,20,18,16;...
    47,45,43,41,39,37,35,33,31,29,27,25,23,21,19,17;...
    49,51,53,55,57,59,61,63,1,3,5,7,9,11,13,15;...
   48,50,52,54,56,58,60,62,0,2,4,6,8,10,12,14];
% What is the sequential ordering of the Probe omnetics connector that
% matches the HeadStage numbering
OmneticsProbeNum = [2,4,6,8,10,12,14,16,18,20,22,24,26,28,30,32;...
    1,3,5,7,9,11,13,15,17,19,21,23,25,27,29,31;...
    63,61,59,57,55,53,51,49,47,45,43,41,39,37,35,33;...
    64,62,60,58,56,54,52,50,48,46,44,42,40,38,36,34];



%%% For each probe channel identify the xy location, sensor number, and desired sensorChan number
%%% Match to these set of 4 entries the probe channel number.

%%% Provided example is a single linear shank probe where channel
%%% numbers are listed from top to bottom in the order that they run. In
%%% this situation the channel numbers will mismatch between raw Intan data
%%% and processed data, but the processed channel numbers will run
%%% sequentially in XY space. (Suggested method).

%%% Alternativly, CleanProbeNum can run sequentially leading it to match
%%% raw Intan channel numbering but keeping processed data misarranged
%%% geographically

% What is the list of Probe channel numbers - (Broken here for clarity; every 20)
CleanProbeNum = [26,35,33,24,37,28,41,39,27,40,23,36,38,25,34,21,22,43,30,20,...
    45,29,17,50,48,47,18,32,46,19,42,44,12,53,4,14,51,3,15,1,...
    31,49,16,2,52,13,56,54,8,61,63,10,59,6,55,57,5,58,9,62,...
    60,7,64,11];

% What is the corresponding X and Y location of the probe channels
ProbeXLoc = zeros(1,64); 
ProbeYLoc = 20*[1:64];
% What is the final output probe lettering, probe sensor num, and channel
% number that we want to assign to each of the listed channels (In the
% order that they are listed above
WantedProbeLettering = repmat('A', 1, 64);
ProbeSensorNum = ones(1,64);
SensorChanNum = 1:64;


% Use the provided function to take the user input matchings and reorder
% things such that they are appropriate for a channel map

[sortedSensor, sortedSensChan, sortedX, sortedY, sortedLetter] = ...
    OrderProbeChannels(IntanChanNum, HeadStageIntanNum, OmneticsProbeNum, ...
    CleanProbeNum, ProbeXLoc, ProbeYLoc, ProbeSensorNum, SensorChanNum, WantedProbeLettering);
% 
% NOTE: The fuction 'ChechChannelMapIsSorted' can take the .txt channel map
% file and verify that sorting and appropriate copy/paste has been performed.
