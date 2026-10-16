%% Example GC script.

% fd is a cell array of file directories to search.

%% Find the best CSC for each session

% Initialize the storage for the names of the best CSCs.
OFCbestCSC = cell(size(fd));
VSbestCSC = cell(size(fd));
for iF=1:numel(fd)
    pushdir(fd{iF});
    
    % Replace with your own init function
    sd = RRInit;
    
    % Find the target number of the OFC and vStr
    TargetOFC = find(strcmpi('OFC',sd.ExpKeys.Target));
    TargetVS = find(strcmpi('vStr',sd.ExpKeys.Target));
    % Find the tetrode targets that correspond to the OFC and vStr target
    % numbers
    OFCcsc = find(sd.ExpKeys.TetrodeTargets==TargetOFC);
    VScsc = find(sd.ExpKeys.TetrodeTargets==TargetVS);
    
    % For each OFC tetrode, get the filename
    ofcList = cell(length(OFCcsc),1);
    for iOFC=1:length(OFCcsc)
        searchStr = sprintf('R*-*CSC%02dr*.ncs',OFCcsc(iOFC));
        fn = FindFiles(searchStr,'CheckSubdirs',false);
        if ~isempty(fn)
            ofcList{iOFC} = fn{1};
        end
    end
    
    % For each vStr tetrode, get the filename
    vsList = cell(length(VScsc),1);
    for iVS=1:length(VScsc)
        searchStr = sprintf('R*-*CSC%02dr*.ncs',VScsc(iVS));
        fn = FindFiles(searchStr,'CheckSubdirs',false);
        if ~isempty(fn)
            vsList{iVS} = fn{1};
        end
    end

    % Find the CSC for each structure with the most power in gamma-50 band.
    OFCbestCSC{iF} = maxCSCpower(ofcList,35,65);
    VSbestCSC{iF} = maxCSCpower(vsList,35,65);
    
    popdir
end

%% Downsampling and ARIMA model prediction error

Fs = 500;
arima_order = [25 1];

OFCresidFiles = cell(size(fdSorted.OFCbestCSC));
VSresidFiles = cell(size(fdSorted.VSbestCSC));

for iF=1:numel(fd)
    pushdir(fd{iF});
    
    % Load keys file.
    SSN = GetSSN;
    SSN_keys = strrep(SSN,'-','_');
    keysSrch = [SSN_keys '*_keys.m'];
    keysfn = FindFiles(keysSrch,'CheckSubdirs',false);
    keysfn = keysfn{1};
    [path,keysfn,ext] = fileparts(keysfn);
    eval(keysfn);
    t1 = ExpKeys.TimeOnTrack;
    t2 = ExpKeys.TimeOffTrack;
    
    disp('OFC...')
    
    bestCSC = LoadCSC(OFCbestCSC{iF});
    bestCSC = bestCSC.restrict(t1,t2);
    
    % Downsampling factor
    factor = ceil((1/bestCSC.dt)/(Fs));
    OFCresids = wrap_ARIMA_modelPE(bestCSC,'downsampleFactor',factor,'arima_order',[25 1]);
    save([SSN '-OFCresids.mat'],'OFCresids');
	disp([SSN '-OFCresids.mat saved.'])
    OFCresidFiles{iSSN} = [fd{iF} '\' SSN '-OFCresids.mat'];
    clear OFCresids bestCSC
    
    bestCSC = LoadCSC(VSbestCSC{iF});
    bestCSC = bestCSC.restrict(t1,t2);

    factor = ceil((1/bestCSC.dt)/(Fs));
    VSresids = wrap_ARIMA_model(VSbestCSC,'downsampleFactor',factor,'arima_order',[25 1]);
    save([SSN '-VSresids.mat'],'VSresids');
    disp([SSN '-VSresids.mat saved.'])
    
    VSresidFiles{iSSN} = [fd{iF} '\' SSN '-VSresids.mat'];    
    clear VSresids bestCSC

    popdir;
end

%% Granger causality

for iF=1:numel(fd)
    pushdir(fd{iF});
    
    disp(fd{iF});
    % Replace with init function
    sd = RRInit;
    
    disp('Loading OFC residual file...')
    load(OFCresidFiles{iF});
    disp('Loading vStr residual file...')
    load(VSresidFiles{iF});
    CSCs = cell(2,1);
    CSCs{1} = OFCresids;
    CSCs{2} = VSresids;
    
    t0 = sd.EnteringZoneTime;                 % Entering zone time
    t0 = t0(~isnan(t0));
    window = [0 0.5];                         % Window around entering zone time
    dT = 1/Fs;                                % Step size of CSC samples in window
    momax = ceil(0.25/dT);                    % Max model order is ~2 theta cycles.
    fres = ceil((1/dT)/2);                    % For 1 bin per Hz, there will be Nyquist frequency bins

    disp('Granger causality...')
    disp('**********************************************')
    GCobj(iF) = wrap_fullGC_analysis(CSCs,t0,window,'momax',momax,'names',{'OFC' 'vStr'},'dT',dT,'fres',fres);
    
    clear OFCresids VSresids
    
    popdir;
end