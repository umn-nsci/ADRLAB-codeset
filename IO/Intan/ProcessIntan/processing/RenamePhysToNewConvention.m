function [processedFiles,absentFiles] = RenamePhysToNewConvention(chanMap_Old,chanMap_New,oldDir,newDir,varargin)

% Use this function to rename old phys recordings (LFP, Units, MUA, WFs)
% from the prior silicon probe naming conventions (Si01_01.t) to the new
% naming conventions (SiA1_01.t) established summer 2022. This will copy
% all of the provided data according to a provided old channel map and
% directory and new channel map and directory. Original files are
% identified based on names derived from the channel map and renamed
% according to names derived from the new channel map. NOTE that this is
% critically dependent on the idexing being identical between the two
% channel maps.
%
% Inputs:
% chanMap_Old/New: File names of the standard channel map files that will
%       be used to identify file names.
% old/newDir: The directory of the old files and the new locaiton you would
%       like renamed things to be saved to. Note that this code will not
%       handle any form of subdirectories, do that yourself.
%
% Variable inputs
% deleteFiles: see below
% various file name roots: This should be the standard lab naming
%       conventions but adjust as needed to match your data. These are used
%       to identify file names for the respective phys types.
% dataToConvert: What type of data do you want to process?
%   Options: 'LFP' 'Units' 'WFs' 'Templates'
%
% Outputs
% processedFiles/absentFiles: Structurs listing the file names of all
%       original files that were processed or that you tried to work with
%       but did not exist (this will also throw messages)

% GWD Aug 2022

% NOTE: A lot of this code probably could be made more streamlined with
% looping through different data types, dynamic structure naming, or a
% bunch of subfunction; Most of the processes are replicated with subtle
% variations. However, because there are a lot of moving parts and a bunch
% of little steps, things are fully written out for each processes in
% sequence to each one can be worked through in one place and largely
% independnet of other components.


% Can delete the original files after they have been coppied over. This
% will both prevent original files from being copied to duplicate outputs,
% and also show if everything has been sucessfully moved over (nothing
% left). Good to do **IF** you have backups elsewhere
deleteFiles = 0;

tFileRoot = '.t'; % What is the suffix on the spike time files
muaFileRoot = '._t'; % Suffix for MUA
waveFormSuffix = '_WF.mat'; % What is the suffix on the WF matlab files
templateSuffix = '_WFTemp.mat'; % Suffix for kilosort Template files
lFPSuffix = '.lfp'; % Suffix for LFP data
lFPTime = 'LfpTime.dat'; % LFP time data

probeRootName = 'Si';

dataToConvert = {'LFP' 'Units' 'WFs' 'Templates'};

process_varargin(varargin);

%%

% Make sure that the new directory exists
if ~exist(newDir,'dir')
    mkdir(newDir)
end

if iscell(dataToConvert)
    if strcmp(dataToConvert{1},'All')
        dataToConvert = {'LFP' 'Units' 'WFs' 'Templates'};
    end
elseif strcmp(dataToConvert,'All')
    dataToConvert = {'LFP' 'Units' 'WFs' 'Templates'};
end

% Get the old and new channel map names
[~, ~, sensor_Old, ~, ~, ~, sensorChan_Old] = GetChannelMap(chanMap_Old,'checkIsSorted',0,'checkHasAllFields',0);
[~, ~, sensor_New, ~, ~, ~, sensorChan_New ,~, ~, probeLetter_New] = GetChannelMap(chanMap_New);

assert(isequal(length(sensor_Old),length(sensor_New)),'Your channel map counts do not match. That is a major problem')
nChan = length(sensor_Old);

% Initialize reporting outputs
absentFiles = struct;
processedFiles = struct;
for iX = 1:length(dataToConvert)
    absentFiles.(dataToConvert{iX}) = cell(0);
    processedFiles.(dataToConvert{iX}) = cell(0);
end


%% Process LFP data

if ismember('LFP',dataToConvert)    
    
    % Copy over the Time files. This requires no renaming of things
    lfpTimeFN = FindFiles(['*',lFPTime],'StartingDirectory',oldDir,'CheckSubdirs',0);    
    for iX = 1:length(lfpTimeFN)
        if ~strcmp(lfpTimeFN{iX},strrep(lfpTimeFN{iX},oldDir,newDir))
            copyfile(lfpTimeFN{iX},strrep(lfpTimeFN{iX},oldDir,newDir),'f')
            processedFiles.LFP = cat(1,processedFiles.LFP,lfpTimeFN{iX});
            if deleteFiles
                delete(lfpTimeFN{iX});
            end
        end
    end
    
    % Copy over the LFP data files
    lfpDataFN = FindFiles(['*',lFPSuffix],'StartingDirectory',oldDir,'CheckSubdirs',0);
    
    % For each channel in the channel map, find the old and new file
    % namings, find the LFP that matches the old name, move things w/ new
    % name, delete as requested
    for iX = 1:nChan
        % Get the old and new naming strings for the LFP of interest
        origSaveStr = sprintf('%s%0.2d_%0.2d%s',probeRootName,sensor_Old(iX),sensorChan_Old(iX),lFPSuffix);
        newSaveStr = sprintf('%s%s%d_%0.2d%s',probeRootName,probeLetter_New(iX),sensor_New(iX),sensorChan_New(iX),lFPSuffix);
        
        % Figure out which LFP file matches this channel map entry
        selectedLFP = find(cellfun(@(x) contains(x,origSaveStr),lfpDataFN));
        assert(length(selectedLFP)<2,'You have more than one file that matches the channel map. That is a major problem')
        
        if isempty(selectedLFP)
            absentFiles.LFP = cat(1,absentFiles.LFP,origSaveStr);
            fprintf('Your selected LFP file (%s) does not seem to exist \n',origSaveStr)            
        else
            oldFN = lfpDataFN{selectedLFP};
            % Swap Directories
            midFN = strrep(oldFN,oldDir,newDir);
            % Swap naming strings
            newFN = strrep(midFN,origSaveStr,newSaveStr);
            copyfile(oldFN,newFN,'f')
            
            processedFiles.LFP = cat(1,processedFiles.LFP,oldFN);
            % Delete if wanted
            if deleteFiles
                delete(oldFN);
            end
        end
    end
    
    fprintf('Done w/ reconfiguring LFPs for %s \n',oldDir)
end

%% Process Unit Data

if ismember('Units',dataToConvert)
    
    % Get the unique entries of the sensor (only need to do once per sensor
    [allSensors,allSensorIdx_Old] = unique(sensor_Old);
    
    % File names for all Units/MUA
    unitFNs = FindFiles(['*',tFileRoot],'StartingDirectory',oldDir,'CheckSubdirs',0);
    muaFNs = FindFiles(['*',muaFileRoot],'StartingDirectory',oldDir,'CheckSubdirs',0);
    
    for iX = 1:length(allSensors)
        % Get the FN_Root for the sensor of interest and the idx into the
        % full channel map for that sensor
        sensorID_Root = sprintf('%s%0.2d_',probeRootName,allSensors(iX));
        chanMapIdx = allSensorIdx_Old(iX);
        
        % Which units came from that sensor
        validUnits = find(cellfun(@(x) contains(x,sensorID_Root),unitFNs));
        validMUA = find(cellfun(@(x) contains(x,sensorID_Root),muaFNs));
        
        % Find the number of valid units, the naming of the MUAs and
        % determine if the MUAs need to be renumbered
        nValidUnits = length(validUnits);
        muaCellNum = nan(length(validMUA),1);
        for iY = 1:length(validMUA)
            tempName = muaFNs{validMUA(iY)};
            startIdx = strfind(tempName,sensorID_Root);
            endIdx = strfind(tempName,muaFileRoot);
            muaCellNum(iY) = str2double(tempName(startIdx+length(sensorID_Root):endIdx-1));
        end
        % MUAs don't start from the last good unit, rename them
        renumberMUA = any(muaCellNum<=nValidUnits);
        
        % Naming convention of the Silicon Probe, Old and New
        origSaveStr = sprintf('%s%0.2d_',probeRootName,sensor_Old(chanMapIdx));
        newSaveStr = sprintf('%s%s%d_',probeRootName,probeLetter_New(chanMapIdx),sensor_New(chanMapIdx));
        
        % Loop through all of the Valid .T units
        for iY = 1:length(validUnits)
            unitIdx = validUnits(iY);
            oldFN = unitFNs{unitIdx};
            % New Dir
            midFN = strrep(oldFN,oldDir,newDir);
            % New name convention
            newFN = strrep(midFN,origSaveStr,newSaveStr);
            copyfile(oldFN,newFN,'f')
            
            processedFiles.Units = cat(1,processedFiles.Units,oldFN);
            if deleteFiles
                delete(oldFN);
            end
            
            % Copy over the WFs
            if ismember('WFs',dataToConvert)
                % Grab the WF file associated with the T file
                oldWF = strrep(oldFN,tFileRoot,[tFileRoot(2:end),waveFormSuffix]);
                if ~exist(oldWF,'file')
                    absentFiles.WFs = cat(1,absentFiles.WFs,oldWF);
                     fprintf('Your selected WF file (%s) does not seem to exist \n',[muaFileRoot(2:end),waveFormSuffix])
                    continue
                end
                
                % Rename to new Dir and new name convention
                midWF = strrep(oldWF,oldDir,newDir);
                newWF = strrep(midWF,origSaveStr,newSaveStr);
                copyfile(oldWF,newWF,'f')
                processedFiles.WFs = cat(1,processedFiles.WFs,oldWF);
                if deleteFiles
                    delete(oldWF);
                end
            end
            
            % Copy over the kilosort template
            if ismember('Templates',dataToConvert)
                oldWF = strrep(oldFN,tFileRoot,[tFileRoot(2:end),templateSuffix]);
                if ~exist(oldWF,'file')
                    absentFiles.Templates = cat(1,absentFiles.Templates,oldWF);
                     fprintf('Your selected Template file (%s) does not seem to exist \n',[muaFileRoot(2:end),templateSuffix])
                    continue
                end
                midWF = strrep(oldWF,oldDir,newDir);
                newWF = strrep(midWF,origSaveStr,newSaveStr);
                copyfile(oldWF,newWF,'f')
                processedFiles.Templates = cat(1,processedFiles.Templates,oldWF);
                if deleteFiles
                    delete(oldWF);
                end
            end
        end
        
        % Loop through all of the valid MUA ._T files
        for iY = 1:length(validMUA)
            unitIdx = validMUA(iY);
            oldFN = muaFNs{unitIdx};
            midFN = strrep(oldFN,oldDir,newDir);
            newFN = strrep(midFN,origSaveStr,newSaveStr);
            
            % If we are renumbering the MUAs, add the current number to the
            % total valid units on this sensor
            if renumberMUA
                newFN = strrep(newFN,sprintf('%s%0.2d',newSaveStr,muaCellNum(iY)),sprintf('%s%0.2d',newSaveStr,muaCellNum(iY)+nValidUnits));
            end
            copyfile(oldFN,newFN,'f')
            processedFiles.Units = cat(1,processedFiles.Units,oldFN);
            if deleteFiles
                delete(oldFN);
            end
            
            % And move WFs
            if ismember('WFs',dataToConvert)
                oldWF = strrep(oldFN,muaFileRoot,[muaFileRoot(2:end),waveFormSuffix]);
                if ~exist(oldWF,'file')
                    absentFiles.WFs = cat(1,absentFiles.WFs,oldWF);
                    fprintf('Your selected WF file (%s) does not seem to exist \n',[muaFileRoot(2:end),waveFormSuffix])
                    continue
                end
                midWF = strrep(oldWF,oldDir,newDir);
                newWF = strrep(midWF,origSaveStr,newSaveStr);
                if renumberMUA
                    newWF = strrep(newWF,sprintf('%s%0.2d',newSaveStr,muaCellNum(iY)),sprintf('%s%0.2d',newSaveStr,muaCellNum(iY)+nValidUnits));
                end
                
                copyfile(oldWF,newWF,'f')
                processedFiles.WFs = cat(1,processedFiles.WFs,oldWF);
                if deleteFiles
                    delete(oldWF);
                end
            end
            
            % And Kilosort Templates
            if ismember('Templates',dataToConvert)
                oldWF = strrep(oldFN,muaFileRoot,[muaFileRoot(2:end),templateSuffix]);
                if ~exist(oldWF,'file')
                    absentFiles.Templates = cat(1,absentFiles.Templates,oldWF);
                    fprintf('Your selected Template file (%s) does not seem to exist \n',[muaFileRoot(2:end),templateSuffix])
                    continue
                end
                midWF = strrep(oldWF,oldDir,newDir);
                newWF = strrep(midWF,origSaveStr,newSaveStr);
                if renumberMUA
                    newWF = strrep(newWF,sprintf('%s%0.2d',newSaveStr,muaCellNum(iY)),sprintf('%s%0.2d',newSaveStr,muaCellNum(iY)+nValidUnits));
                end
                copyfile(oldWF,newWF,'f')
                processedFiles.Templates = cat(1,processedFiles.Templates,oldWF);
                if deleteFiles
                    delete(oldWF);
                end
            end
        end
    end
    
    fprintf('Done w/ reconfiguring Unit Data for %s \n',oldDir)
    
else
    % If we were not moving unit data (.T or ._T) but still want to move WF
    % data this happens here. It is a little more complicated as requires
    % going to find the file names directly, as opposed to just working off
    % of the existing unit data as above. Same general approch though.
    if ismember('WFs',dataToConvert)
        % Get the unique entries of the sensor (only need to do once per sensor
        [allSensors,allSensorIdx_Old] = unique(sensor_Old);
        
        % File names for all Units/MUA
        unitWFs = FindFiles(['*',tFileRoot(2:end),waveFormSuffix],'StartingDirectory',oldDir,'CheckSubdirs',0);
        muaWFs = FindFiles(['*',muaFileRoot(2:end),waveFormSuffix],'StartingDirectory',oldDir,'CheckSubdirs',0);
        
        % .T files are those that were not listed in the MUA grouping.
        % Because of the redundency in names the tFileRoot will also pick
        % up _t files.
        validUnits = cellfun(@(x) ~ismember(x,muaWFs),unitWFs);
        unitWFs = unitWFs(validUnits);
        
        for iX = 1:length(allSensors)
            % Get the FN_Root for the sensor of interest and the idx into the
            % full channel map for that sensor
            sensorID_Root = sprintf('%s%0.2d_',probeRootName,allSensors(iX));
            chanMapIdx = allSensorIdx_Old(iX);
            
            % Which units came from that sensor
            validUnits = find(cellfun(@(x) contains(x,sensorID_Root),unitWFs));
            validMUA = find(cellfun(@(x) contains(x,sensorID_Root),muaWFs));
            
            % Find the number of valid units, the naming of the MUAs and
            % determine if the MUAs need to be renumbered
            nValidUnits = length(validUnits);
            muaCellNum = nan(length(validMUA),1);
            for iY = 1:length(validMUA)
                tempName = muaWFs{validMUA(iY)};
                startIdx = strfind(tempName,sensorID_Root);
                endIdx = strfind(tempName,muaFileRoot);
                muaCellNum(iY) = str2double(tempName(startIdx+length(sensorID_Root):endIdx-1));
            end
            renumberMUA = any(muaCellNum<=nValidUnits);
            
            % Naming convention of the Silicon Probe
            origSaveStr = sprintf('%s%0.2d_',probeRootName,sensor_Old(chanMapIdx));
            newSaveStr = sprintf('%s%s%d_',probeRootName,probeLetter_New(chanMapIdx),sensor_New(chanMapIdx));
            
            % Loop through all of the Valid .T units WFs
            for iY = 1:length(validUnits)
                unitIdx = validUnits(iY);
                oldFN = unitWFs{unitIdx};
                midFN = strrep(oldFN,oldDir,newDir);
                newFN = strrep(midFN,origSaveStr,newSaveStr);
                copyfile(oldFN,newFN,'f')
                
                processedFiles.WFs = cat(1,processedFiles.WFs,oldFN);
                if deleteFiles
                    delete(oldFN);
                end
            end
            
            % Loop through all of the valid MUA ._T files
            for iY = 1:length(validMUA)
                unitIdx = validMUA(iY);
                oldFN = muaWFs{unitIdx};
                midFN = strrep(oldFN,oldDir,newDir);
                newFN = strrep(midFN,origSaveStr,newSaveStr);
                
                if renumberMUA
                    newFN = strrep(newFN,sprintf('%s%0.2d',newSaveStr,muaCellNum(iY)),sprintf('%s%0.2d',newSaveStr,muaCellNum(iY)+nValidUnits));
                end
                copyfile(oldFN,newFN,'f')
                processedFiles.WFs = cat(1,processedFiles.WFs,oldFN);
                if deleteFiles
                    delete(oldFN);
                end
            end
        end
        
        fprintf('Done w/ reconfiguring WF Data for %s \n',oldDir)
    end
    
    % Do this again fro the template data. Same process, just a different
    % suffix on the file name
    if ismember('Templates',dataToConvert)
        % Get the unique entries of the sensor (only need to do once per sensor
        [allSensors,allSensorIdx_Old] = unique(sensor_Old);
        
        % File names for all Units/MUA
        unitWFs = FindFiles(['*',tFileRoot(2:end),templateSuffix],'StartingDirectory',oldDir,'CheckSubdirs',0);
        muaWFs = FindFiles(['*',muaFileRoot(2:end),templateSuffix],'StartingDirectory',oldDir,'CheckSubdirs',0);
        
        validUnits = cellfun(@(x) ~ismember(x,muaWFs),unitWFs);
        unitWFs = unitWFs(validUnits);
        
        for iX = 1:length(allSensors)
            % Get the FN_Root for the sensor of interest and the idx into the
            % full channel map for that sensor
            sensorID_Root = sprintf('%s%0.2d_',probeRootName,allSensors(iX));
            chanMapIdx = allSensorIdx_Old(iX);
            
            % Which units came from that sensor
            validUnits = find(cellfun(@(x) contains(x,sensorID_Root),unitWFs));
            validMUA = find(cellfun(@(x) contains(x,sensorID_Root),muaWFs));
            
            % Find the number of valid units, the naming of the MUAs and
            % determine if the MUAs need to be renumbered
            nValidUnits = length(validUnits);
            muaCellNum = nan(length(validMUA));
            for iY = 1:length(validMUA)
                tempName = muaWFs{validMUA(iY)};
                startIdx = strfind(tempName,sensorID_Root);
                endIdx = strfind(tempName,muaFileRoot)
                muaCellNum = str2double(tempName(startIdx+length(sensorID_Root):endIdx-1));
            end
            renumberMUA = any(muaCellNum<=nValidUnits);
            
            % Naming convention of the Silicon Probe
            origSaveStr = sprintf('%s%0.2d_',probeRootName,sensor_Old(chanMapIdx));
            newSaveStr = sprintf('%s%s%d_',probeRootName,probeLetter_New(chanMapIdx),sensor_New(chanMapIdx));
            
            % Loop through all of the Valid .T units WFs
            for iY = 1:length(validUnits)
                unitIdx = validUnits(iY);
                oldFN = unitWFs{unitIdx};
                midFN = strrep(oldFN,oldDir,newDir);
                newFN = strrep(midFN,origSaveStr,newSaveStr);
                copyfile(oldFN,newFN,'f')
                
                processedFiles.WFs = cat(1,processedFiles.WFs,oldFN);
                if deleteFiles
                    delete(oldFN);
                end
            end
            
            % Loop through all of the valid MUA ._T files
            for iY = 1:length(validMUA)
                unitIdx = validMUA(iY);
                oldFN = muaWFs{unitIdx};
                midFN = strrep(oldFN,oldDir,newDir);
                newFN = strrep(midFN,origSaveStr,newSaveStr);
                
                if renumberMUA
                    newFN = strrep(newFN,sprintf('%s%0.2d',newSaveStr,muaCellNum(iY)),sprintf('%s%0.2d',newSaveStr,muaCellNum(iY)+nValidUnits));
                end
                copyfile(oldFN,newFN,'f')
                processedFiles.WFs = cat(1,processedFiles.WFs,oldFN);
                if deleteFiles
                    delete(oldFN);
                end
            end
        end
        
        fprintf('Done w/ reconfiguring Template Data for %s \n',oldDir)
    end
    
end


