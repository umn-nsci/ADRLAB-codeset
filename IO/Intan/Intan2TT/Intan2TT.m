function Intan2TT(fn_in, fn_out, varargin)

% Intan2TT(fn_in, fn_out, varargin)
% 
% fn_in : cell array of filenames [typically 4 .dat files]
%         assumes that intan saved the data as one file per channel
% fn_out: TT file name out
% 
% 

fd_in = '';
fd_out = '';
time_file = 'time.dat';

fs = 30000;
spike_highpass_cutoff = 250;

intan2uV = 0.195;

spike_trigger = 75;  % uV;

nSamp = 45;   % 1.5 ms
spike_prequel = 15;  % 0.5 ms

process_varargin(varargin);
spike_window = (1:nSamp) - spike_prequel;

% instruct
fprintf('Converting ');
for iF = 1:length(fn_in)
    fprintf('... %s ', fn_in{iF});
end
fprintf('--> %s.\n', fn_out);    

% check all fns
if ~iscell(fn_in) && ischar(fn_in)
    fn_in = {fn_in};
end
assert(iscell(fn_in) & all(cellfun(@ischar, fn_in)));

nCh = length(fn_in);
for iCh = 1:nCh
    fn_in{iCh} = fullfile(fd_in, fn_in{iCh});
    assert(exist(fn_in{iCh}, 'file'));
end

% load intan files
function S = ReadOneIntanRaw(fn)
    fid = fopen(fn, 'r');
    S = fread(fid, 'int16'); %Read in the data as int16s
    fclose(fid);
    S = S * intan2uV;
end

% load and filter each channel
filtered_data = cell(nCh,1);
for iCh = 1:nCh
    raw_data = ReadOneIntanRaw(fn_in{iCh});    
    filtered_data{iCh} = Intan_Biquad_Filter(raw_data, 'spike', 'fs', fs, 'fc', spike_highpass_cutoff);
end

% find spikes
is_spiking = false(size(filtered_data{1}));
for iCh = 1:nCh
    is_spiking = is_spiking | (filtered_data{iCh} < -spike_trigger);
end
spike_times = find(~is_spiking(1:(end-1)) & is_spiking(2:end));

% extraction requires have to have room on both sides available
spike_times(spike_times < (spike_prequel + 1)) = [];  % remove too early
spike_times(spike_times > (length(filtered_data{1}) - spike_window(end) - 1)) = [];

% align spikes to min (INTAN goes DOWN) 
nT = length(spike_times);
for iT = 1:nT
    m0 = inf; ix0 = nan;
    for iCh = 1:nCh
        spike = filtered_data{iCh}(spike_times(iT) + spike_window);        
        [m,ix] = min(spike);
        if m < m0
            m0 = m; ix0 = ix;
        end
    end
    if ~isnan(ix0)
        spike_times(iT) = spike_times(iT) + spike_window(1) + ix0;
    else
        spike_times(iT) = nan;
    end
end
spike_times(isnan(spike_times)) = [];

% extraction requires have to have room on both sides available
spike_times(spike_times < (spike_prequel + 1)) = [];  % remove too early
spike_times(spike_times > (length(filtered_data{1}) - spike_window(end) - 1)) = [];

% remove spikes that are too close
while true
    too_close = find(diff(spike_times) < spike_prequel + 1);
    if isempty(too_close), break; end
    spike_times(too_close + 1) = [];
end

% extract spikes
nT = length(spike_times);
WV = nan(nT, nCh, nSamp);
for iCh = 1:nCh
    for iT = 1:nT
        WV(iT,iCh,:) = filtered_data{iCh}(spike_times(iT) + spike_window);
    end
end
    
T = spike_times / fs;

% write to .mat
save(fullfile(fd_out, fn_out), 'T', 'WV');

end