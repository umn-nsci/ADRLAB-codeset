function TaskData = RG_ParseRobogatorOutput(fnIN)

% TaskData = ParseRobogatorOutput(fn)
%
% takes the output of a TaskControlFile and generates matlab data from it
%
% requires Matlab > 2020


% Setup TaskData
TaskData.TimeOnTrack = [];
TaskData.TimeOffTrack = [];

TaskData.ZoneEntry = [];
TaskData.ZoneExit = [];
TaskData.ZoneIn = [];

TaskData.FeederTimes = [];
TaskData.FeedersFired = [];

TaskData.Attacks = [];

TaskData.Pause = [];
TaskData.Continue = [];

TaskData.lapsPreAttack = []; %CCD added 2024-02-12 
TaskData.pAttack = []; %CCD added 2024-02-12 
TaskData.pAttack2 = []; %CCD added 2024-02-12 

function tf = strcmpN(a, b) % compares a to b only length of b
tf = strncmp(a,b,length(b));
end

% Read and parse the file
A = readlines(fnIN);
nLines = length(A);
for iL = 1:nLines
    if (A(iL)==""), continue; end
    [t, b] = strtok(A(iL),':'); % get time
    t = str2double(t);

    b = convertStringsToChars(b);
    if strcmpN(b, ': Session start')
        TaskData.TimeOnTrack = t;
    elseif strcmpN(b, ': Session complete')
        TaskData.TimeOffTrack = t;
    elseif strcmpN(b, ': Enter')
        z = sscanf(b, ': Enter Zone %d.');
        if z > 0
            TaskData.ZoneEntry(end+1) = t;
            TaskData.ZoneIn(end+1) = z;
        end
    elseif strcmpN(b, ': Exit')
        z = sscanf(b, ': Exit Zone %d.');
        if z > 0
            TaskData.ZoneExit(end+1) = t;
        end
    elseif strcmpN(b, ': --- Fire Feeder')
        z = sscanf(b, ': --- Fire Feeder %d!');
        TaskData.FeederTimes(end+1) = t;
        TaskData.FeedersFired(end+1) = z;
    elseif strcmpN(b, ':  --- Fire Feeder') % there's a typo in early versions that has two f***ing spaces
        z = sscanf(b, ':  --- Fire Feeder %d!');
        TaskData.FeederTimes(end+1) = t;
        TaskData.FeedersFired(end+1) = z;
    elseif strcmpN(b, ': ROBOT ATTACKS!') %CCD 2024-02-12 changed to ': ROBOT ATTACKS!' from Robot Attacks 
        TaskData.Attacks(end+1) = t;
    elseif strcmpN(b, ': PAUSED experiment.')
        TaskData.Pause(end+1) = t;
    elseif strcmpN(b, ': CONTINUING experiment')
        TaskData.Continue(end+1) = t;
    elseif strcmpN(b, ': PARM')  % parameters
        b = b(7:end); % strip off PARM
        [parm, value] = strtok(b, ' '); % ': PARM lapsPreAttack 15' or ': PARM pAttack 5.000'
        TaskData.(parm) = value;
    else
        error("Unknown behavior line: %s\n", A(iL));
    end
end

% check it
if (length(TaskData.ZoneEntry) == length(TaskData.ZoneExit)+1)  % ended in a zone
    if TaskData.TimeOffTrack == TaskData.ZoneEntry(end)
        TaskData.ZoneEntry(end) = [];
        TaskData.ZoneIn(end) = [];
    else
        TaskData.ZoneExit(end+1) = TaskData.TimeOffTrack;
    end   
end
assert(length(TaskData.ZoneEntry)==length(TaskData.ZoneExit));
assert(length(TaskData.ZoneIn)==length(TaskData.ZoneEntry));
assert(all(TaskData.ZoneExit - TaskData.ZoneEntry > 0));

assert(length(TaskData.Pause) == length(TaskData.Continue));
assert(all(TaskData.Continue - TaskData.Pause > 0));

end %CCD added 2024-02-09 got error  File: RG_ParseRobogatorOutput.m Line: 82 Column: 53...
% The function "strcmpN" was closed with an 'end', but at least one other function definition was not...
% To avoid confusion when using nested functions, it is illegal to use both conventions in the same file.