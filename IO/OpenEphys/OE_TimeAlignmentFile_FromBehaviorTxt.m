function OE_TimeAlignmentFile_FromBehaviorTxt(txtstring, events, event_ID, options)

% Generate_TimeAlignmentFile(txtstring, digital_fd, options)
%   txtstring = the string to look for (such as "--- Fire Feeder 2")
%   events = OE events tsd
%   event_id = integer flag for event to match
%
% Read the behavior file, 
%    combine with digital in file to generate a
%    time_alignment file
%
% options
%   fd = pwd
%   behavior_fn = file to look for txtstring in, defaults to file found with '*behavior.txt'
%   repeat = if there are multiple triggers with each behavioral marker
%      (such as nPellets > 1
%   time_alignment_fn = file to write out, defaults to 'time_alignme
% nt.mat'
%   negative_trigger = are the triggers down or up, defaults to true
%   max_trigger_width = 0.01 (seconds) useful because arduino initial
%       settings can produce triggers that are not TTL pulses1
%
% ADR 2025-07-14

arguments
    txtstring (1,:) char;
    events
    event_ID (1,1) double;

    options.fd (1,:) char = pwd;  
    options.repeat = 1;
    options.behavior_fn = '*behavior.txt';
    options.time_alignment_fn = 'time_alignment.mat';
    options.negative_trigger = true;
    options.max_trigger_width = 0.01; % seconds      

    options.debug = false;
    options.save = true;
end
notempty = @(x)~isempty(x);

% behavior times
behavior_fn = FindFile(options.behavior_fn, 'StartingDirectory', options.fd, 'ZeroFilesOK', false);
L = readlines(behavior_fn);
ix = cellfun(notempty, strfind(L, txtstring));
behavior_times  = arrayfun(@Find_Time_in_Line, L(ix));

% intan times
k = find(events.data == event_ID);
k = k(1:options.repeat:end);
intan_times = events.T(k)';

assert(length(intan_times)==length(behavior_times));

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

    function t = Find_Time_in_Line(L)
        time = strtok(L, ':');
        t = str2double(time);
    end
end