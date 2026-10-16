function Generate_TimeAlignmentFile_FromStartStop(options)

% Generate_TimeAlignmentFile_FromStartStop(options)
%
% Read the behavior file, look for Session start and Session complete
%    combine with digital in file to generate a
%    time_alignment file
%
% options
%   fd = pwd
%   behavior_fn = file to look for txtstring in, defaults to file found with '*behavior.txt'
%   digital_fn = 'board-DIGITAL-IN-02.dat'
%   session_start_string = 'Session start'
%   session_complete_string = 'Session complete'
%   time_alignment_fn = file to write out, defaults to 'time_alignment.mat'
%   negative_trigger = are the triggers down or up, defaults to true
%   max_trigger_width = 0.01 (seconds) useful because arduino initial
%       settings can produce triggers that are not TTL pulses1
%
% ADR 2025-07-14
arguments
    options.fd (1,:) char = pwd;  
    
    options.digital_fn = 'board-DIGITAL-IN-02.dat';
    options.session_start_string = 'Session start';
    options.session_complete_string = 'Session complete';
    
    options.behavior_fn = '*behavior.txt';
    options.time_alignment_fn = 'time_alignment.mat';
    options.negative_trigger = true;
    options.max_trigger_width = 0.01; % seconds   

    options.intan_limit = [];  % can use -inf or inf to ignore start /end

    options.debug = false;
    options.save = true;
end

notempty = @(x)~isempty(x);

% behavior times
behavior_fn = FindFile(options.behavior_fn, 'StartingDirectory', options.fd, 'ZeroFilesOK', false);
[start, stop] = Parse_Behavior_fn(behavior_fn);
behavior_times = [start stop];

% get fs
if ~exist(fullfile(options.fd, 'rhd2000.mat'))
    pushdir(options.fd); Intan_RHD2000_to_MATLAB; popdir;
end
rhd = load(fullfile(options.fd, 'rhd2000.mat'));
fs = rhd.frequency_parameters.board_dig_in_sample_rate;

% intan times
digital_fn = FindFile(options.digital_fn, 'StartingDirectory', options.fd, 'ZeroFilesOK', false);
T = LoadIntanTime(fullfile(options.fd, 'time.dat'), fs);
D = LoadIntanRaw(digital_fn);
if options.negative_trigger, D = -D; end
if ~isempty(options.intan_limit)
    k = T > options.intan_limit(1) & T < options.intan_limit(2);
    T = T(k);
    D = D(k);
end
[~,p] = findpeaks(D);

keep = true(size(p));  delta = fs * options.max_trigger_width;
for iP = 1:length(p)
    keep(iP) = (D(p(iP)-delta) < D(p(iP))) && (D(p(iP)+delta) < D(p(iP)));
end
p = p(keep);
assert(length(p)==2);
intan_times = T(p);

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