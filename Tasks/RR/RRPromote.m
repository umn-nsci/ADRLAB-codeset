function RRPromote(varargin)
% Promotes restaurant row.
% 'InjSeq'      (default false)         injection sequence
% 'Injection'   (default 'DREADD')      type of injection sequence
% 'Aname'       (default 'A')           indicator of condition A
% 'Bname'       (default 'B')           indicator of condition B
% 'Acond'       (default ask)           un-blind-ed condition A
% 'Bcond'       (default ask)           un-blind-ed condition B
%
% 'Behavior'    (default 'StableRR')    Behavioural task: StableRR, RR4x20, etc.
% 'Protocol'    (default 'Behavior')    Behavior or Hyperdrive
% 'Rename'      (default false)         rename CSC, NTT, NEV, etc.
% 'Upload'      (default false)         copy directory to InProcess
% 'fd'          (default all)           file directories to process

InjSeq = false;
Injection = 'DREADD';
Aname = 'A';
Bname = 'B';
Acond = '';
Bcond = '';
Behavior = 'StableRR';
Protocol = 'Behavior';
Upload = false;
Rename = false;

fn = FindFiles('RR-*.mat');
fd = cell(length(fn),1);
for f = 1 : length(fn)
    fd{f} = fileparts(fn{f});
end
fd = unique(fd);
process_varargin(varargin);

if isempty(Acond)
    Acond = input(['True condition marked blind as ' Aname ': '],'s');
end
if isempty(Bcond)
    Bcond = input(['True condition marked blind as ' Bname ': '],'s');
end
Names = {Aname; Bname};
Conds = {Acond; Bcond};

disp('Processing sessions:')
for d = 1 : length(fd)
    pushdir(fd{d});
    folder = fd{d};
    delim = regexpi(folder,'\');
    SSN = folder(max(delim)+1:end);
    fprintf('\n')
    disp(SSN);
    
    % Look for the summary e-mail text file to automate the process.
    sumfn = FindFile('*-summary.txt');
    summaryTxt = process_summaryfile(sumfn);
    
    % if a field is empty, ask about it.
    if InjSeq
        while isempty(summaryTxt.Drug)
            summaryTxt.Drug = input([SSN ' Blinded drug: '],'s');
        end

        idCond = strcmpi(summaryTxt.Drug,Names);
        SSNcond = Conds{idCond};

        while ~isempty(summaryTxt.Drug) && isnan(summaryTxt.Dose)
            summaryTxt.Dose = input([SSN ' Dose: ']);
        end
        Behavior0 = [Behavior ' ' Injection ' Injection Sequence'];
    else
        SSNcond = '';
        summaryTxt.Dose = nan;
        Behavior0 = Behavior;
    end
    
    while isempty(summaryTxt.Weight)
        summaryTxt.Weight = input([SSN ' Weight: ']);
    end
    if isempty(summaryTxt.Blocks)
        summaryTxt.Blocks = input([SSN ' Blocks [0]: ']);
        if isempty(summaryTxt.Blocks); summaryTxt.Blocks = 0; end
    end
    if isempty(summaryTxt.Nudges)
        summaryTxt.Nudges = input([SSN ' Nudges [0]: ']);
        if isempty(summaryTxt.Nudges); summaryTxt.Nudges = 0; end
    end
    if isempty(summaryTxt.PostFeed)
        summaryTxt.Weight = input([SSN ' Post-feed [0]: ']);
        if isempty(summaryTxt.PostFeed); summaryTxt.PostFeed = 0; end
    end
    
    % Is there a CSV of the tetrode depth?
    if strncmp('H',Protocol,1)
        TTdepth = FindFile('*-TTdepth.csv');
    else
        TTdepth = [];
    end
    
    sd=RRInit('Behavior',Behavior0,'Protocol',Protocol,'UseDepthCSV',TTdepth,'Condition',SSNcond,'Dose',summaryTxt.Dose,...
        'Weight',summaryTxt.Weight,'Blocks',summaryTxt.Blocks,'Nudges',summaryTxt.Nudges,'PostFeed',summaryTxt.PostFeed);
        
    save([SSN '-sd.mat'],'sd')
    
    if Rename
        disp('Renaming files...')
        RRRenameFiles(SSN);
    end
    
    if Upload
        idRAT = regexpi(SSN,'R[0-9][0-9][0-9]');
        RAT = SSN(idRAT:idRAT+3);
        disp(['Uploading files to inProcess for rat ' RAT ', session ' SSN '...'])
        sourceSD = FindFiles('R*-sd.mat','CheckSubdirs',0);
        sourceKEYS = FindFiles('R*_keys.m','CheckSubdirs',0);
        sourceNCS = FindFiles('R*.ncs','CheckSubdirs',0);
        sourceNEV = FindFiles('R*.nev','CheckSubdirs',0);
        sourceT = FindFiles('R*.t','CheckSubdirs',0);
        sourceUST = FindFiles('R*._t','CheckSubdirs',0);
        sourceCQ = FindFiles('R*-CluQual.mat','CheckSubdirs',0);
        sourceWV = FindFiles('R*-wv.mat','CheckSubdirs',0);
        sourceZIP = FindFiles('R*-VT*.zip','CheckSubdirs',0);
        sourceVT = FindFiles('R*-VT.mat','CheckSubdirs',0);
        sourceTXT = FindFiles('RR-*.txt','CheckSubdirs',0);
        
        sources = cat(1,sourceSD,sourceKEYS,sourceNCS,sourceNEV,sourceT,sourceUST,sourceCQ,sourceWV,sourceZIP,sourceVT,sourceTXT);
        
        for iFile = 1 : length(sources)
            fromFile = sources{iFile};
            [fd,fn,ext] = fileparts(fromFile);
            toFile = ['\\adrlab15\db\DataInProcess\' RAT '\' SSN '\' fn ext];
            if ~isdir(['\\adrlab15\db\DataInProcess\' RAT])
                disp(['Creating directory ' RAT ' on adrlab15\db\DataInProcess'])
                mkdir('\\adrlab15\db\DataInProcess\',RAT)
            end
            if ~isdir(['\\adrlab15\db\DataInProcess\' RAT '\' SSN])
                disp(['Creating directory ' SSN ' on adrlab15\db\DataInProcess\' RAT])
                mkdir(['\\adrlab15\db\DataInProcess\' RAT],SSN)
            end
            
            fprintf('\n');
            try
                fprintf('%s... ',[fn ext]);
                copyfile(fromFile,toFile)
                fprintf('done');
            catch exception
                fprintf('\n');
                disp(['Could not copy from ' fromFile ' to ' toFile])
                disp(exception.message)
            end
        end
    end
    fprintf('\n****************************\n')
    popdir;
end