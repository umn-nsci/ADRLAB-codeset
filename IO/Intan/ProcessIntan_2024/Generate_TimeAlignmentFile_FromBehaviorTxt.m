function Generate_TimeAlignmentFile_FromBehaviorTxt(txtstring, digital_fn, options)

% Generate_TimeAlignmentFile(txtstring, digital_fd, options)
%   txtstring = the string to look for (such as "--- Fire Feeder 2")
%   digital_fn = board-digital file to use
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
%   time_alignment_fn = file to write out, defaults to 'time_alignment.mat'
%   negative_trigger = are the triggers down or up, defaults to true
%   max_trigger_width = 0.01 (seconds) useful because arduino initial
%       settings can produce triggers that are not TTL pulses1
%
% ADR 2025-07-14

arguments
    txtstring (1,:) char;
    digital_fn (1,:) char;
    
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

if ~exist(fullfile(options.fd, 'rhd2000.mat'))
    pushdir(options.fd); Intan_RHD2000_to_MATLAB; popdir;
end
rhd = load(fullfile(options.fd, 'rhd2000.mat'));
fs = rhd.frequency_parameters.board_dig_in_sample_rate;

% behavior times
behavior_fn = FindFile(options.behavior_fn, 'StartingDirectory', options.fd, 'ZeroFilesOK', false);
L = readlines(behavior_fn);
ix = cellfun(notempty, strfind(L, txtstring));
behavior_times  = arrayfun(@Find_Time_in_Line, L(ix));

% intan times
digital_fn = FindFile(digital_fn, 'StartingDirectory', options.fd, 'ZeroFilesOK', false);
T = LoadIntanTime(fullfile(options.fd, 'time.dat'), fs);
D = LoadIntanRaw(digital_fn);
if options.negative_trigger, D = -D; end
[~,p] = findpeaks(D);

keep = true(size(p));  
delta = fs * options.max_trigger_width;
for iP = 1:length(p)
    keep(iP) = (D(p(iP)-delta) < D(p(iP))) && (D(p(iP)+delta) < D(p(iP)));
end
p = p(keep);

p = p(1:options.repeat:end);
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

    function t = Find_Time_in_Line(L)
        time = strtok(L, ':');
        t = str2double(time);
    end
end