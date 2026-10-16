function metaData = ConvertRedishProbeMetadata(inputFN)


% Takes an excel data (originally a google doc) containing metadata for
% silicon probe recordings from the Redish lab and reads things into
% matlab. Make sure that when 

% GWD Oct 2022

%%

% Metadata sheet names that will be ignored
sheetsToIgnore = {'Template' 'Test'};
paramsHeaderEntry = 'Experimenter';
lastHeaderEntry = 'Who conducted the recordings';

inputFN = [inputFN '.xlsx'];
[~, sheets] = xlsfinfo(inputFN);

dataIdx = 0;

templateIdx = find(ismember('Template',sheets));
try
[~,~,templateData] = xlsread(inputFN,templateIdx,'','basic');
catch 'MATLAB:minrhs'
    error('Check to verify that your downloaded excel file is not read-only. Try panning around and resaving the file')
end

nEntries = length(find(cellfun(@ischar,templateData(:,1))));
    headerRows = find(ismember(templateData(1:nEntries,1),lastHeaderEntry));

paramHeaderIdx = find(ismember(templateData(1:nEntries,1),paramsHeaderEntry));
nParam = length(find(cellfun(@ischar,templateData(paramHeaderIdx,:))));

for s = 1:length(sheets)
    if ismember(sheets{s},sheetsToIgnore)
        continue
    end
    
    [~,~,sheetData] = xlsread(inputFN,s,'','basic');
    
    % Identify number of entries on this sheet
    nEntries = length(find(cellfun(@ischar,sheetData(:,1))));
    paramHeaderIdx = find(ismember(templateData(1:nEntries,1),paramsHeaderEntry));
    nParam_Sheet = length(find(cellfun(@ischar,templateData(paramHeaderIdx,:))));
    paramFields = sheetData(paramHeaderIdx,1:nParam_Sheet);
    
    % Verify that the header location and number of entries match the
    % original template
    assert(isequal(headerRows,find(ismember(sheetData(1:nEntries,1),lastHeaderEntry))),'This sheet does not have the the right header formating: %s',sheets{s})
    assert(isequal(nParam,nParam_Sheet),'This sheet dones not have the right number of parameter entries: %s',sheets{s})
    
    nEntries = nEntries - headerRows; %Remove the top rows as they are headers
    
    for iE = 1:nEntries
        dataIdx = dataIdx + 1;        
        currEntry = iE+headerRows;
        
        for iP = 1:nParam
            switch paramFields{iP}
                % These are all strings
                case {'Experimenter' 'SSN' 'Sex' 'Target' 'Hemisphere' 'System' 'ProbeModel' 'ProbeSN' 'Reuse' 'DriveStyle' 'DepthRef'}
                    if isempty(sheetData{currEntry,iP}) | isnan(sheetData{currEntry,iP})
                        metaData.(paramFields{iP}){dataIdx,1} = 'UNKNOWN';
                    else
                        metaData.(paramFields{iP})(dataIdx,1) = sheetData(currEntry,iP);
                    end
                    
                    % This is a column vector of 2 entries
                case {'Coordinates'}
                    if isempty(sheetData{currEntry,iP}) | isnan(sheetData{currEntry,iP})
                        metaData.(paramFields{iP})(dataIdx,1:2) = [nan,nan];
                    else
                        metaData.(paramFields{iP})(dataIdx,1:2) = str2num(sheetData{currEntry,iP});
                    end
                    
                    % These are single numbers
                case {'IntialDepth' 'nProbes' 'nShanks' 'nChannels' 'RecordingLength' 'PostopDay' 'nUnits' 'PrevTurn' 'curDepth'}
                    if isempty(sheetData{currEntry,iP})
                        metaData.(paramFields{iP})(dataIdx,1) = nan;
                    else
                        metaData.(paramFields{iP})(dataIdx,1) = sheetData{currEntry,iP};
                    end
                    
                otherwise
                    error('You have a field entry that is currently undefined. How did that happen?!?')
            end
            
        end
    end
end
        
        
        
