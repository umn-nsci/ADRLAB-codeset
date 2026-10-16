function SaveSpikeTimesFromKilosort_legacy(timePath, fpathIn, fpath, chanMapFname, sensor_str, rawFname, varargin)
% Write .t, ._t, and .spikes files for spikes cut in Phy/KilosortV2.
% Before running this function, you should run kilosort on your raw data
% and sort/merge/split+save the clusters in Phy.

% *** Note this version specifically applies to outputs processed by
% Kilosort Version 2. The two methods (V1 and V2) seem to be broadly comparable but
% output slightly differently. Most notably, V2 predetermines any dead
% channels and removes them from the analysis. Thus the channel count from
% output templates may be less than the original input channel count. ***

%
% USAGE
%   SaveSpikeTimesFromKilosort(timePath, fpathIn, fpath, chanMapFname, ...
%       sensor_str, 'OptArgName', OptArgValue);
%
% INPUT
%   timePath - path containing timestamps (board-DIN-00.dat etc)
%   fpathIn - directory containing KiloSort output .npy files
%   fpath - directory path for output .t files
%   chanMapFname - channel map filename
%   sensor_str - string with the sensor (e.g. "TT" or "Si")
%   rawFname - filename of raw kilosort-formatted binary data file
%
% OPTIONAL INPUT
%   System - System to run on: 'Intan' (default) or 'Neuralynx'
%   GetTime - whether or not to get aligned time (default = true)
%   WriteSpikesFiles - whether or not to write .spikes files (containing
%       the spike waveforms) in addition to the .t files (default = true)
%   SaveTemplateWF - whether or not to save a matrix of the tample WF shape
%       for each saved cluster. fnames follow t/_t + '_WF.mat' added (defalut = false)
%   CMR - whether or not to use common median referencing (default = true)
%   FiltType - 'n' for none, 'w' for wavelet filter, 'r' for RC, 'b' for
%       acausal butterworth,  'f' for FIR (default = 'b')
%
% OUTPUT
%   - Writes .t files for each cluster marked as "good" in Phy
%   - Writes ._t files for each cluster marked as "mua" in Phy
%   - Writes .spikes files for all spikes (good, mua, and noise)
%   - Writes a .mat file with a Time x Channels matrix of the template WF
%       for each saved cluster
%
% Jan 2020
%   GDiehl Adapted from SaveSpikeTimesFromKilosort written by BHasz

% GWD Oct 23 2020 fixed an issue with idx kilosort2 included channels
% against channel map conencted channels.

% David Redish Lab, University of Minnesota Twin Cities


%% Default settings
System = 'Intan';
AddSsn = true;
GetTime = true;
WriteSpikesFiles = false;
WriteRawWFs = true;
WriteTemplateWFs = false;
WFsFor_T = false; % Do you want to write templates/WF files for _T clusters
CMR = true;
FiltType = 'b';
KilosortVersion = 1;

minISI = 150e-6; % 150uSec or < 5 samples @ 30k or 32k
spikeToUse = 'First'; % Any later spikes are due to non-local triggering and conduction lag
process_varargin(varargin);


%% Filenames

% .npy files
spike_time_fname = fullfile(fpathIn, 'spike_times.npy');
spike_clusters_fname = fullfile(fpathIn, 'spike_clusters.npy');
spike_templates_fname = fullfile(fpathIn, 'spike_templates.npy');
spike_template_dat_fname = fullfile(fpathIn, 'templates.npy');


% New version of Phy outputs cluster groups in a slightly different
% format/name
if exist(fullfile(fpathIn, 'cluster_groups.csv'),'file')
    cluster_groups_fname = fullfile(fpathIn, 'cluster_group.csv');
    cluster_Info_fname = fullfile(fpathIn, 'cluster_info.csv');
    origClusGroups = 'cluster_groups.csv';
    origClusInfo = 'cluster_info.csv';
else
    cluster_groups_fname = fullfile(fpathIn, 'cluster_group.tsv');
    cluster_Info_fname = fullfile(fpathIn, 'cluster_info.tsv');
    origClusGroups = 'cluster_groups.tsv';
    origClusInfo = 'cluster_info.tsv';
end

% SSN
ssn = SSNFromPath([fpath filesep]);

%% Copy clustering files to a new directory for retention

[~, KiloDir] = fileparts(fpathIn); % Kilosort Folder
clustersDir = fullfile(fpath,[ssn,'-Clusters'],KiloDir);
if ~exist(clustersDir,'dir')
    mkdir(clustersDir)
end
copyfile(spike_time_fname,fullfile(clustersDir, 'spike_times.npy'))
copyfile(spike_clusters_fname,fullfile(clustersDir, 'spike_clusters.npy'))
copyfile(spike_templates_fname,fullfile(clustersDir, 'spike_templates.npy'))
copyfile(spike_template_dat_fname,fullfile(clustersDir, 'templates.npy'))
copyfile(cluster_groups_fname,fullfile(clustersDir, origClusGroups))
copyfile(cluster_Info_fname,fullfile(clustersDir, origClusInfo))


%% Load Intan -> TT/Si Probe channel map
[~, channel_map, sensor, ~, fs, ~, ~, connected, sensorChan] = ...
    GetChannelMap_kilosort(chanMapFname);

nChan = numel(channel_map);

% Nsensors = size(channel_map, 1);
%**** ADR 2021 12 07 was max(sensor) but that breaks when one sensors is 0
uniqueSensors = unique(sensor(:));
Nsensors = length(uniqueSensors);   

if KilosortVersion == 2
    rezFile = fullfile(fpathIn,'rez.mat');
    rez = load(rezFile);
    rez = rez.rez;
    
    % Figure out which of the connected channels were used in the kilosort
    % cut. % Corrected GWD Oct 23 2020
    connected_t = connected'; % Transpose to match the orig kilosort grouping by sensor/shank
    connectedIdx = find(connected_t(:)); 
    % Idx of orig chan map that were used by kilo2
    cutIdx = connectedIdx(rez.ops.igood);    
    kilo2Connected_t = false(size(connected_t));
    % Logical of chan used by kilo2
    kilo2Connected_t(cutIdx) = true;
    
    % Transpose back to match orig connected
    kilo2connected = kilo2Connected_t';

    
    % Original coding that is WRONG in its indexing
% %     % Take the originally connected channels, and throw out any that KiloSort2 did not want.
% %     connected = rez.ops.igood(connected);
    
    copyfile(rezFile,fullfile(clustersDir, 'rez.mat'))
end

%% Get Synchronized time

% Intan system, use aligned time
if strcmp(System, 'Intan')
    timeFname = [timePath filesep 'time-aligned.dat'];
    clkFname = [timePath filesep 'board-DIN-00.dat'];
    dataFname = [timePath filesep 'board-DIN-01.dat'];
    
    % Aligned time file has already been written
    if GetTime && exist(timeFname, 'file')==2
        T = LoadIntanLfpTime(timeFname);
        
        % Get aligned time vector straight from timestamps
    elseif GetTime && exist(clkFname, 'file')==2 && exist(dataFname, 'file')==2 %timestamps?
        WriteSyncedNeuralTimesFile(clkFname, dataFname, timeFname, GetTime); % Write it 
        T = LoadIntanLfpTime(timeFname); % Then load it  
        
        % No aligned time, just use default Intan time
    else
        warning('NO TIMESTAMPS FOUND. Using default intan time. YOU WILL NOT BE ABLE TO SYNC TRACKING AND NEURAL DATA!  Hit any key to continue if this is OK.');
        pause;
        Tname = [timePath filesep 'time.dat']; %filename for time
        T = LoadIntanTime(Tname, fs);
    end
    
    % Neuralynx, use time from file
elseif strcmp(System, 'Neuralynx')
    if AddSsn
        fname = [timePath filesep ssn '-P' sprintf('%0.2d',channel_map(1)) '.ncs'];
    else
        fname = [timePath filesep 'P' sprintf('%0.2d',channel_map(1)) '.ncs'];
    end
    [CSCout,~,~] = LoadCSC(fname);
    T = CSCout.T;
    
    % Unknown system
else
    error(['Unsupported System: ' System])
end

%% Load spike times
ST = readNPY(spike_time_fname);

% Make sure that there is still TimeStamp data for the very last spikes
inTimeFrame = ST < length(T);
ST = ST(inTimeFrame);

validSpikes = true(1,length(ST));

%% Load clusters

% Read cluster IDs for each spike
C = readNPY(spike_clusters_fname);
C = C(inTimeFrame);

% Read cluster info
cid = [];
cinf = [];
fid = fopen(cluster_groups_fname);
fgetl(fid); %discard 1st line
tline = fgetl(fid);
while ischar(tline) %until we've reached the end of file,
    twords = textscan(tline, '%s');
    cid = [cid; str2double(twords{1}{1})]; %#ok<AGROW>
    if strcmp('noise', twords{1}{2}) %noise
        cinf = [cinf; 0];  %#ok<AGROW>
    elseif strcmp('mua', twords{1}{2}) %mua
        cinf = [cinf; 1];  %#ok<AGROW>
    elseif strcmp('good', twords{1}{2}) %good
        cinf = [cinf; 2];  %#ok<AGROW>
    else
        cinf = [cinf; 3];  %#ok<AGROW>
    end
    tline = fgetl(fid); %get next line
end
fclose(fid); %close file


%% Find what sensor each spike is on from templates

% Load templates for each spike
Temps = readNPY(spike_templates_fname);
Temps = Temps(inTimeFrame);

% Find what sensor each template is on from spike templates
Sids = sensor'; % sensor ID of each channel
%Sids = Sids(kilo2connected'); % sensor ID of each channel %bjs 1/5/21 is this just for kilosort2?
TP = readNPY(spike_template_dat_fname); %spike templates (Ntemplates-by-Nsamples-by-Nchannels matrix)
Stemps = nan(size(TP,1),1); %what sensor each template is on
for iT = 1:size(TP,1) %for each spike template,
    enC = squeeze(sum(power(TP(iT,:,:),2),2)); %energy of this template on each channel
    [~,mind] = max(enC); %channel w/ max energy
    Stemps(iT) = Sids(mind); %sensor ID for this template
end

% Find what sensor each spike was on
SpikeSens = Temps;
uTemps = unique(Temps); %unique template IDs
for iT = 1:length(uTemps)
    SpikeSens(Temps==uTemps(iT)) = Stemps(uTemps(iT)+1);
end


%% Write a .t file for each good cluster
% While doing so it will also write the Template WF used in Kilosort

Ns = 0; %count of number of spikes
GoodCount = ones(Nsensors,1); %count for each sensor of .t files written
MuaCount = ones(Nsensors,1); %count for each sensor of ._t files written

% Initialize for each cluser to be used for writing RawWF data later
clusSens = nan(1,length(cid)); % Sensor Num
clusNum = nan(1,length(cid)); % Cell Number
clusType = nan(1,length(cid)); % Type of Cluster (1==._t; 2==.t; nan==noise/unassigned)


TemplateWF = struct;
% Kilosort transpose to group sensors in old 2D mode
sensor_t = sensor';
sensorChan_t = sensorChan';

% Identify the channel naming for each entry into the WF fields
sortedChanNames = cell(Nsensors,1);
sortingOrder = cell(Nsensors,1);
for iS = 1:Nsensors
    sensorIdx = find(sensor_t == uniqueSensors(iS));
    WFChanNames = arrayfun(@(x)  sprintf('%s%0.2d_%0.2d', sensor_str, sensor_t(x), sensorChan_t(x)),sensorIdx,'uniformoutput',0);    
    % Sort the channels such that they run in sequence
    [sortedChanNames{iS}, sortingOrder{iS}] = sort(WFChanNames);
end


for iC = 1:length(cid) %for each cluster,
    tST = T(ST(C==cid(iC))); % times of spikes in this cluster
    
    [valid_tST, clus_Valid]= checkSpikesForViability(tST,minISI,'spikeToUse',spikeToUse);  
    validSpikes(C==cid(iC)) = clus_Valid;
    
    tsens = find(uniqueSensors == mode(SpikeSens(C==cid(iC)))); %sensor ID for this cluster    
    clusSens(iC) = tsens;         
    tID = mode(Temps(C==cid(iC)))+1; % KiloTemplate ID for this cluster
    
    tempWFData = nan(size(TP,2),nChan); % Templace WF (Time x Channels as ordered by orig channel_map)
    switch KilosortVersion
        case 1
            tempWFData(:,:) = TP(tID,:,:); % Full template WF of this cluster (all kilosorted data)
        case 2
            tempWFData(:,reshape(kilo2connected',[],1)) = TP(tID,:,:); % Full template WF of this cluster (all kilosorted data)
        otherwise
            error('Unknown kilosort version');
    end
    sensorWFData = tempWFData(:,sensor_t == uniqueSensors(tsens)); % template WF data of only those channels on the sensor of interest
    
    % Sort the template data to run in sequence
    sortedWFData = sensorWFData(:,sortingOrder{tsens});
    % Store the WF and Channel data for the sensor of the unit
    TemplateWF.WFData = sortedWFData;
    TemplateWF.ChanName = sortedChanNames{tsens};
    
    nGood = sum(cinf==2);
    
    if cinf(iC)==2 % write .t files for good clusters
        fname = sprintf('%s\\%s-%s%0.2d_%0.2d.t', fpath, ssn, ...
            sensor_str, tsens, GoodCount(tsens)); % .t filename
        WriteSpikeTimesFile(fname, valid_tST); % write the .t file
        
        clusNum(iC) = GoodCount(tsens);
        clusType(iC) = 2;
        
        if WriteTemplateWFs
            fname_WF = sprintf('%s\\%s-%s%0.2d_%0.2dt_WFTemp', fpath, ssn, ...
                sensor_str, tsens, GoodCount(tsens)); % Template WF filename
            save(fname_WF,'-struct','TemplateWF')
        end
        
        GoodCount(tsens) = GoodCount(tsens) + 1; %add to good clusters
        Ns = Ns + length(valid_tST); %count total number of spikes
        
    elseif cinf(iC)==1 %write ._t files for MUA clusters
        fname = sprintf('%s\\%s-%s%0.2d_%0.2d._t', fpath, ssn, ...
            sensor_str, tsens,  nGood + MuaCount(tsens)); % .t filename *** ADR 2021 12 07 changed to make a single counting of .t and ._t files
        WriteSpikeTimesFile(fname, valid_tST); % write the .t file
        
        clusNum(iC) = MuaCount(tsens);
        clusType(iC) = 1;
        
        if WriteTemplateWFs && WFsFor_T
            fname_WF = sprintf('%s\\%s-%s%0.2d_%0.2d_t_WFTemp', fpath, ssn, ...
                sensor_str, tsens, nGood  + MuaCount(tsens)); % Template WF filename  *** ADR 2021 12 07 changed to make a single counting of .t and ._t files
            save(fname_WF,'-struct','TemplateWF')
        end
        
        MuaCount(tsens) = MuaCount(tsens) + 1; %add to good clusters
        Ns = Ns + length(valid_tST); %count total number of spikes
    end %and don't write .t files for noise clusters
end
fprintf('  Wrote %d .t files and %d ._t files ( %d spikes )\n', ...
    sum(GoodCount)-length(GoodCount), sum(MuaCount)-length(MuaCount), Ns);


%% Collect up and write WF files for each saved unit (.t/._t)

if WriteRawWFs
    
    % Decompose the full Intan/Kilosort file into indiviual channels
    singleChannelFiles = cell(size(connected));
    singleChannelFiles(connected) = decomposeIntanSingleFile(rawFname,fpath,sum(connected(:)));    
    
    disp('  Writing WaveForm files...')
    sens = unique(sensor);
    for iS = 1:length(sens)
        fprintf('  Sensor %d / %d ...\n', iS, length(sens));
        
        tinds = SpikeSens==sens(iS); %indexes of spikes on this sensor
        clus = clusSens == sens(iS);% Indexs of clusterDefs on this sensor 
        
        if nnz(tinds)>0
            tT = ST(tinds); %spike times for spikes on this sensor
            tC = C(tinds);  %cluster IDs for spikes on this sensor
            
            cID = cid(clus); % ClusterID from Kilosort for each cluster on this sensor
            cNum = clusNum(clus); % Cluster Number for file name purposes
            cTyp = clusType(clus); % Cluster Type (Good/MUA)
                        
            
            sensorValid = validSpikes(tinds); % Only keep the valid spikes based on minISI
            tT = tT(sensorValid);
            tC = tC(sensorValid);            
            
            if WFsFor_T
                clusToUse =  cTyp == 2 | cTyp == 1 ;
            else
                clusToUse =  cTyp == 2;
            end            
            
            % Write WaveForm data from this sensor
            WriteSingleSensorWaveformsFromKilosort_raw(tT, tC, ...
                cID(clusToUse), cNum(clusToUse), cTyp(clusToUse), singleChannelFiles,...
                fpath, chanMapFname, ssn, sens(iS), sensor_str, 'FiltType', FiltType);
            
            Ns = length(tT);
            Nclu = length(cID);
            
            fprintf('    Extracted WFs for %d spikes\n', Ns);
            fprintf('    %d putative clusters (inc. good, cutoff, and noise)\n', Nclu);
        else
            fprintf('    No spikes detected on Sensor %d\n', iS);
        end
    end
    
    % Delete the single channel files
    for f = 1:length(singleChannelFiles)
        delete(singleChannelFiles{f});
    end
    
else
    disp('  Skipping writing WaveForm files.')
end

%% Write a .spikes and .clu file for each sensor


%%% Note: This approch is not really viable as the file sizes are too large
%%% to do anything with in MClust.

if WriteSpikesFiles
    
    disp('  Writing .spikes files...')
    sens = unique(sensor);
    for iS = 1:length(sens)
        fprintf('  Sensor %d / %d ...\n', iS, length(sens));
        tinds = SpikeSens==sens(iS); %indexes of spikes on this sensor
        if nnz(tinds)>0
            tT = ST(tinds); %spike times for spikes on this sensor
            tC = C(tinds);  %cluster IDs for spikes on this sensor
            
            sensorValid = validSpikes(tinds); % Only keep the valid spikes based on minISI
            tT = tT(sensorValid);
            tC = tC(sensorValid);
            
            [Ns, Nclu] = ...
                WriteSingleSensorSpikesFromKilosort_raw(tT, tC, ... write
                rawFname, T, fpath, chanMapFname, ssn, ...      spikes
                sens(iS), sensor_str, ...                       to
                'CMR', CMR, 'FiltType', FiltType); %            file
            fprintf('    Extracted %d spikes\n', Ns);
            fprintf('    %d putative clusters (inc. good, cutoff, and noise)\n', Nclu);
        else
            fprintf('    No spikes detected on Sensor %d\n', iS);
        end
    end
    
else
    disp('  Skipping writing .spikes files.')
end



end
