function OE_TimeAlignmentFile_FromStartStop(behavior_fn, events, options)

% OE_TimeAlignmentFile_FromStartStop(behavior, events, options)
%
% Read the behavior file, look for Session start and Session complete
%    combine with digital in file to generate a
%    time_alignment file
%
% INPUTS
%   behavior_fn = file to look for txtstring in, defaults to file found with '*behavior.txt'
%   events = output of OE_ReadEvents
%
% options
%   event_ID = 4
%   session_start_string = 'Session start'
%   session_complete_string = 'Session complete'
%   time_alignment_fn = file to write out, defaults to 'time_alignment.mat'
%
% ADR 2026-06-09 w/ JGP

arguments
    behavior_fn
    events
    
    options.event_ID = 4;
    options.session_start_string = 'Session start';
    options.session_complete_string = 'Session complete';    
    options.time_alignment_fn = 'time_alignment.mat';

    options.debug = false;
    options.save = true;
end
notempty = @(x)~isempty(x);

% behavior times
[start, stop] = Parse_Behavior_fn(behavior_fn);
behavior_times = [start stop];

% intan times
k = find(events.data == options.event_ID);
assert(numel(k)==2);
intan_times = events.T(k)';

% show 
if options.debug
    plot(intan_times, behavior_times, 'o');
    xlabel('Ephys time'); ylabel('Behavior time');
    title(sprintf('Alignment? "%s" to Event ID %d', txtstring, event_ID));
    lsline;
end

% write out
if options.save
    save(fullfile(options.fd, options.time_alignment_fn), "behavior_times", "intan_times");
end

    function [start, stop] = Parse_Behavior_fn(fn)
        L = readlines(fn);
        start_ix = cellfun(notempty, strfind(L, options.session_start_string));
        stop_ix = cellfun(notempty, strfind(L, options.session_complete_string));
        start = Find_Time_in_Line(L(start_ix));
        stop = Find_Time_in_Line(L(stop_ix));

        assert(isscalar(start)); assert(isscalar(stop));

    end

    function t = Find_Time_in_Line(L)
        time = strtok(L, ':');
        t = str2double(time);
    end
end