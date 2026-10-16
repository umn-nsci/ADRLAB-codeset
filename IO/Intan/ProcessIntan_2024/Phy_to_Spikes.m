function Phy_to_Spikes(amp_name, SSN, options)

% Phy_to_Spikes(amp_name, SSN, options)
%
% DIRECTORY SHOULD BE STRUCTURED AS
%    RAT / SSN / amp-X
%
%
% INPUTS
%   amp_name = input directory (where the results of Phy are)
%      time-aligned and raw data will be in amp-name's parent directory
%   SSN = SSN for this session
%
% OPTIONS
%   fd_in = input directory (where the raw data is) - assumed to be pwd
%   fd_out = output directory (where the .t and ._t and wv.mat files should go - assumed to be pwd
%   probe = single character identifying the probe - assumed to be last char of amp_name
%
% ADR 2024-09 (w/ CCD)
% ADR 2024-11 (w/ CCD) - added OK to continue, finds own raw_data_channels
%
% ADR 2025-09-12 (w/ CMG) - wv now uses first_OK:last_OK when calculating
%                           mean and std so it doesn't include nans
%                         - added omitnan to sum in normalize_wv
%                         - added skip_OK_check flag (default FALSE!) so
%                         you can tell it not to check if you f*** up your
%                         filenames and might overwrite your data
%                         - (INTERNAL) made Get_raw_data_nS a function
%
% ADR 2025-11 (based on PJC notes) - added phy_templates from Kilosort
%                                  - now saves phy_template
% ADR 2025-12 removed phy_templates (we have better cell waveform
% characterizations now

arguments
    amp_name {char,string}
    SSN (15,1) char

    options.recording_system {char, string} = "Intan"; % Intan or OE or OpenEphys

    options.fd_in {char, string} = pwd;
    options.fd_out {char, string} = pwd;
    options.probe (1,1) char = amp_name(end);
    options.spike_times_fname = fullfile(amp_name, 'spike_times.npy'); %CCD changed from spike_time 12-03-2024
    options.spike_clusters_fname = fullfile(amp_name, 'spike_clusters.npy');
    options.spike_templates_fname = fullfile(amp_name, 'spike_templates.npy');
    options.spike_template_dat_fname = fullfile(amp_name, 'templates.npy');

    options.cluster_groups_fname = fullfile(amp_name, 'cluster_group.tsv');
    options.cluster_info_fname = fullfile(amp_name, 'cluster_info.tsv');

    options.time_aligned_fname = 'time_aligned.dat';  % generally lives in the parent directory

    options.waveform_window = -16:64;

    options.minISI = 150e-6;
    options.spikeToUse = 'First';

    options.do_waveforms = true;
    options.raw_data_channels = {};

    options.do_phy_templates = false;
    options.json_channel_map = [];

    options.skip_OK_check = false;
end

options.spike_times_fname = fullfile(options.fd_in, options.spike_times_fname);
options.spike_clusters_fname = fullfile(options.fd_in, options.spike_clusters_fname);
options.spike_templates_fname = fullfile(options.fd_in, options.spike_templates_fname);
options.spike_template_dat_fname = fullfile(options.fd_in, options.spike_template_dat_fname);
options.cluster_groups_fname = fullfile(options.fd_in, options.cluster_groups_fname);
options.cluster_info_fname = fullfile(options.fd_in, options.cluster_info_fname);
options.time_aligned_fname = fullfile(options.fd_in, options.time_aligned_fname);

if isempty(options.json_channel_map)
    options.json_channel_map = FindFile(sprintf('*%s*.json', amp_name));
end
assert(exist(options.json_channel_map, 'file'));

assert(exist(options.spike_times_fname, 'file'));
assert(exist(options.spike_clusters_fname, 'file'));
assert(exist(options.spike_templates_fname, 'file'));
assert(exist(options.spike_template_dat_fname, 'file'));

assert(exist(options.cluster_groups_fname, 'file'));
assert(exist(options.cluster_info_fname, 'file'));
assert(exist(options.time_aligned_fname, 'file'));

if options.do_waveforms && ...
        isempty(options.raw_data_channels)
    switch (options.recording_system)
        case "Intan"
            % try to find raw data
            fprintf('Looking for raw data in fd_in (%s).\n', options.fd_in)
            options.raw_data_channels = FindFiles(sprintf('%s-???.dat', amp_name), 'StartingDirectory', options.fd_in, 'CheckSubdirs', false);
            if ~isempty(options.raw_data_channels)
                fprintf('... found them.\n');
            elseif isempty(options.raw_data_channels)
                % assumes PROCESSED / RAT / SSN --> RAW / RAT / SSN - ADR does not like this.
                [fd0, SSN_fd] = fileparts(options.fd_in);
                [fd0, rat_fd] = fileparts(fd0);
                raw_directory = fullfile(fd0, '../RAW', rat_fd, SSN_fd); %CCD Changed from raw_directory = fullfile(fd0, '../RAW', rat_fd, SSN_fd, 'NPhys');
                fprintf('Looking for raw data in fd_in (%s).\n', raw_directory);
                options.raw_data_channels = FindFiles(sprintf('%s-???.dat', amp_name), 'StartingDirectory', raw_directory, 'CheckSubdirs', false);
            end
        case {"OpenEphys", "OE"}
            [~,options.raw_data_channels] = OE_ReadOEbin(options.fd_in);
            if isempty(options.raw_data_channels)
                % assumes PROCESSED / RAT / SSN --> RAW / RAT / SSN - ADR does not like this.
                [fd0, SSN_fd] = fileparts(options.fd_in);
                [fd0, rat_fd] = fileparts(fd0);
                raw_directory = fullfile(fd0, '../RAW', rat_fd, SSN_fd); %CCD Changed from raw_directory = fullfile(fd0, '../RAW', rat_fd, SSN_fd, 'NPhys');
                fprintf('Looking for raw data in fd_in (%s).\n', raw_directory);
                [~,options.raw_data_channels] = OE_ReadOEbin(raw_directory);
            end
            options.raw_data_channels = {options.raw_data_channels};
        otherwise
            error("Unknown recording system: %s\n", options.recording_system);
    end
    if ~isempty(options.raw_data_channels)
        fprintf('... found them.\n');
    else
        fprintf('Could not find raw data.  No waveforms available.');
    end
end

%% check parms
fprintf('---------------\n Converting %s: \n     spikes from PHY: %s for amp %s -> %s.\n', SSN, options.fd_in, amp_name, options.fd_out);
disp(options);
if ~isempty(options.raw_data_channels)
    fprintf('first raw data channel = %s.\n', options.raw_data_channels{1})
end

if ~options.skip_OK_check && ~OK_to_continue()
    fprintf('Not OK to continue.  Exiting function.\n')
    return;
end

%% Get Time
T = LoadIntanLfpTime(options.time_aligned_fname);

%%  Spike times
ST = double(readNPY(options.spike_times_fname));  % time for each spike
SC = double(readNPY(options.spike_clusters_fname));  % cluster ID for each spike

ST2keep = ST <= length(T);
ST = ST(ST2keep);
SC = SC(ST2keep);

%% Templates : spike templates (Ntemplates-by-Nsamples-by-Nchannels matrix)
if options.do_phy_templates
    error("Templates don't work")
    % phy_templates = readNPY(options.spike_template_dat_fname);
    % J = Read_JSON_Channel_Map(options.json_channel_map);
    % assert(numel(J.fnames_raw)==size(phy_templates,3));
end

%% read raw data
    function nS = Get_raw_data_channel_nS(fn)
        fn_sz = dir(fn); nS = fn_sz.bytes/2;
    end

if options.do_waveforms
    switch options.recording_system
        case "Intan"
            if ~isempty(options.raw_data_channels)
                raw_fn = options.raw_data_channels;
                [~,raw_fn0] = fileparts(raw_fn);
                %sz = dir(raw_fn{1}); nS = sz.bytes/2;
                nS = Get_raw_data_channel_nS(raw_fn{1});

                % check raw data sizes
                for iC = 1:length(raw_fn)
                    %sz0 = dir(raw_fn{iC});
                    %assert(sz0.bytes == nS*2, 'File %s is a different size?', raw_fn{iC});
                    assert(Get_raw_data_channel_nS(raw_fn{iC})==nS, 'File %s is a different size.', raw_fn{iC});
                end

                nCh = length(raw_fn);
                raw_data = zeros(nCh, nS, 'int16');
                hW = waitbar(0);
                for iC = 1:length(raw_fn)
                    waitbar(iC/nCh, hW, raw_fn0{iC});
                    S = LoadIntanRaw(raw_fn{iC});
                    raw_data(iC,:) = S;
                end
                delete(hW);
            end
        case {"OpenEphys", "OE"}
            D = OE_ReadContinuous(options.raw_data_channels{1});
            raw_data = D.data';
            nCh = size(raw_data,1);
        otherwise
            error("Unknown recording system: %s\n", options.recording_system);
    end
end

%% for all clusters
cid = readtable(options.cluster_groups_fname, "FileType","text", "Delimiter",'\t');
nC = length(cid.group);

nC_good = sum(strcmp(cid.group, 'good'));
nC_mua = sum(strcmp(cid.group, 'mua'));
nC_noise = sum(strcmp(cid.group, 'noise'));
nC_unassigned = nC - nC_good - nC_mua - nC_noise;
fprintf('Found %d _good_ clusters, %d _mua_ clusters, %d _noise_ clusters, with %d unassigned.\n', ...
    nC_good, nC_mua, nC_noise, nC_unassigned);

assert(nC_unassigned == 0);

hW = waitbar(0, 'Processing Clusters');
for iC = 1:nC
    waitbar(iC/nC, hW);
    switch cid.group{iC}
        case 'noise'
            do_cluster = false;
        case 'mua'
            xt = '._t';
            do_cluster = true;
        case 'good'
            xt = '.t';
            do_cluster = true;
        otherwise
            warning('Cluster id %d has a group label of %s.\n', clusters_found.cluster_id(iC), clusters_found.group{iC});
            do_cluster = false;
    end
    if do_cluster

        % spike times (.t or ._t)
        cluster_spike_indices = SC == cid.cluster_id(iC);
        if isempty(cluster_spike_indices), continue; end
        cluster_spike_times = ST(cluster_spike_indices);
        cluster_spike_aligned_times = T(cluster_spike_times);

        [cluster_spike_times, ~] = checkSpikesForViability(cluster_spike_times, options.minISI, ...
            'spikeToUse', options.spikeToUse);

        cell_fname = sprintf('%s-Si%c%c-%03d%s', SSN, options.probe, options.probe, iC, xt); % original cell_fname = sprintf('%s-Si%c%c-%03d%s', SSN, probe, probe, iC, xt);
        WriteSpikeTimesFile(fullfile(options.fd_out, cell_fname), cluster_spike_aligned_times);

        %% waveforms
        if options.do_phy_templates
            error("phy_templates doesn't work")
            % template_mean = squeeze(phy_templates(iC, :, :));
            % template_ChanNames = J.fnames_raw;
            %
            % [~,fn] = fileparts(cell_fname);
            % phy_template_fname = fullfile(options.fd_out, sprintf('%s-phy_template.mat', fn));
            % save(phy_template_fname, 'template_mean', 'template_ChanNames');
        end

        if options.do_waveforms && ~isempty(options.raw_data_channels)
            nSpikes = length(cluster_spike_times);
            wv = nan(nSpikes, nCh, length(options.waveform_window));
            first_OK = find(cluster_spike_times > (- options.waveform_window(1) + 1), 1, 'first');
            last_OK = find(cluster_spike_times < (length(raw_data) - options.waveform_window(end) - 1), 1, 'last');
            for iS = first_OK:last_OK
                wv(iS,:,:) = raw_data(:, cluster_spike_times(iS) + (options.waveform_window));
            end

            wv = wv(first_OK:last_OK,:,:);
            wv = normalize_wv(wv);

            [~,fn] = fileparts(cell_fname);
            wv_fname = fullfile(options.fd_out, sprintf('%s-wv.mat', fn));

            [~,channel_name,~] = cellfun(@fileparts, options.raw_data_channels, 'UniformOutput', false);
            wv_time = options.waveform_window;
            mean_wv = squeeze(mean(wv, 'omitnan'));
            stderr_wv = squeeze(std(wv, 'omitnan'))/sqrt(nSpikes);
            save(wv_fname, 'channel_name','mean_wv', 'stderr_wv', 'wv_time');
        end
    end
end
delete(hW);

end

function wv = normalize_wv(wv)
[nSpikes, nCh, nSamples] = size(wv); %#ok<ASGLU>
for iCh = 1:nCh
    wv(:, iCh, :) = -wv(:,iCh,:) / sum(wv(:,iCh,:), 'all', 'omitnan');
end

end