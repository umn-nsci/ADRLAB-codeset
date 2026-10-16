function sd = TaskInit(fd, options)

% sd = TaskInit(fd)
%
% Generic task initialization function
% checks and loads keys, video-tracker-1, and spikes
%
% ADR 2011-12

% ADR 2022-05-19 With multiple behaviors (n), must have n TaskData files
% and TimeOnTrack and TimeOffTrack must both be length n
%
% ADR 2023-07-20 upcaseExpKeys = true

arguments
    fd = pwd;

    options.include_underscoreT = false;
    options.MultipleBehaviorsOK = false;

    options.upcaseExpKeys = true;
    options.KeysOnly = false;
    options.BehaviorOnly = false;
    options.PositionData = true;
    options.Restrict_to_track = true;
end

assert(exist(fd, 'dir')==7, 'Cannot find directory %s.', fd);

pushdir(fd);

% need to trim trailing slash if necessary
if fd(end)==filesep, fd(end) = []; end
[~, SSN, ~] = fileparts(fd);

%-----------------------
% KEYS
%-----------------------
keysfn = [strrep(SSN, '-', '_') '_keys'];
assert(exist(keysfn, 'file')==2, 'Cannot find keys file %s.', keysfn);
if evalKeys_isFunction(keysfn)
    ExpKeys = feval(keysfn);
else
    eval(keysfn);
end
sd.ExpKeys = ExpKeys;
sd.ExpKeys.SSN = SSN;
sd.ExpKeys.fd = fd;

if options.upcaseExpKeys
    if isfield(sd.ExpKeys, 'sex')
        sd.ExpKeys.Sex = sd.ExpKeys.sex;
        sd.ExpKeys = rmfield(sd.ExpKeys, 'sex');
    end
    if isfield(sd.ExpKeys, 'weight')
        sd.ExpKeys.Weight = sd.ExpKeys.weight;
        sd.ExpKeys = rmfield(sd.ExpKeys, 'weight');
    end
    if isfield(sd.ExpKeys, 'age')
        sd.ExpKeys.Age = sd.ExpKeys.age;
        sd.ExpKeys = rmfield(sd.ExpKeys, 'age');
    end
end

if options.KeysOnly
    popdir;
    return
end

if ~options.MultipleBehaviorsOK
    assert(~iscell(sd.ExpKeys.Behavior), 'Multiple Behaviors');
    assert(isscalar(sd.ExpKeys.TimeOnTrack), 'TimeOnTrack error');
    assert(isscalar(sd.ExpKeys.TimeOffTrack), 'TimeOffTrack error');
else
    if iscell(sd.ExpKeys.Behavior)
        assert(length(sd.ExpKeys.TimeOnTrack)==length(sd.ExpKeys.Behavior), 'TimeOnTrack error');
        assert(length(sd.ExpKeys.TimeOffTrack)==length(sd.ExpKeys.Behavior), 'TimeOffTrack error');
    end
end

%------------------------
% VIDEO TRACKING
%------------------------
if options.PositionData
    W = warning();
    warning off MATLAB:unknownObjectNowStruct
    warning off MATLAB:unknownElementsNowStruc
    vtfn = fullfile(fd, [SSN '-vt.mat']);
    assert(exist(vtfn, 'file')==2, 'Cannot find vt file %s.', vtfn);
    if exist(vtfn, 'file')
        load(vtfn);
        if exist('Vt', 'var'), x = Vt.x; y = Vt.y; end
        if exist('vt', 'var'), x = vt.x; y = vt.y; end
        if isstruct(x), x = tsd(x); end
        if isstruct(y), y = tsd(y); end
        if exist('phi', 'var') && isstruct(phi), phi = tsd(phi); end
        if options.Restrict_to_track
            sd.x = x.restrict(ExpKeys.TimeOnTrack, ExpKeys.TimeOffTrack);
            sd.y = y.restrict(ExpKeys.TimeOnTrack, ExpKeys.TimeOffTrack);
        else
            sd.x = x;
            sd.y = y;
        end

        if exist('Vt', 'var') && isfield(Vt,'x2')
            x2 = tsd(Vt.x2);
            y2 = tsd(Vt.y2);
            if options.Restrict_to_track
                sd.x2 = x2.restrict(ExpKeys.TimeOnTrack, ExpKeys.TimeOffTrack);
                sd.y2 = y2.restrict(ExpKeys.TimeOnTrack, ExpKeys.TimeOffTrack);
            else
                sd.x2 = x2;
                sd.y2 = y2;
            end
        end
    else
        warning('FileNotFound: No VT file found.');
    end
    warning(W);
end
%-------------------------
% EVENTS
%-------------------------
%eventsfn = fullfile(fd, [SSN '-events.Nev']);
%assert(exist(eventsfn, 'file')==2, 'Cannot find events file %s.', eventsfn);

%-------------------------
% SPIKES
%-------------------------
if ~options.BehaviorOnly
    sd.S = {};
    sd.fn = {};

    fc = FindFiles('*.t', 'CheckSubdirs', 0);
    fc = cat(1,fc,FindFiles('*.t64', 'CheckSubdirs', 0));
    if options.include_underscoreT
        fc = cat(1, fc, FindFiles('*._t', 'CheckSubdirs', 0));
        fc = cat(1,fc,FindFiles('*._t64', 'CheckSubdirs', 0));
    end
    if ~isempty(fc)
        S = LoadSpikes(fc);
        if options.Restrict_to_track
            for iC = 1:length(S)
                S{iC} = S{iC}.restrict(ExpKeys.TimeOnTrack, ExpKeys.TimeOffTrack);
            end
        end
        sd.S = S;
        sd.fc = fc;
        sd.fn = cell(size(S));
        for iC = 1:length(fc)
            [~, sd.fn{iC}] = fileparts(sd.fc{iC});
            %             sd.fn{iC} = strrep(sd.fn{iC}, '_', '-');
        end
    end
end
%-----------------------
% TASKDATA
%----------------------
if isfield(sd.ExpKeys, 'TaskFile')
    if iscell(sd.ExpKeys.TaskFile)
        assert(options.MultipleBehaviorsOK, 'Multiple Behaviors');
        assert(length(sd.ExpKeys.TaskFile) == length(sd.ExpKeys.Behavior), 'TaskFiles don''t match Behaviors');
        for iTF = 1:length(sd.ExpKeys.TaskFile)
            TFfn = fullfile(sd.ExpKeys.fd, sd.ExpKeys.TaskFile{iTF});
            if exist(TFfn, 'file')
                sd.TaskData{iTF} = load(TFfn);
            end
        end
    else
        TFfn = fullfile(sd.ExpKeys.fd, sd.ExpKeys.TaskFile);
        if exist(TFfn, 'file')
            sd.TaskData = load(TFfn);
        end
    end
end

if isfield(sd, 'TaskData') && isfield(sd.TaskData, 'TaskData') % stupid double taskdata bug
    sd.TD = sd.TaskData.TaskData;
elseif isfield(sd, 'TaskData') % just one TaskData
    sd.TD = sd.TaskData;
end

popdir; % to match the pushdir(fd) at the top

end

