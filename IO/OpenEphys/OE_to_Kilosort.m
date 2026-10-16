function OE_to_Kilosort(SSN, fd_OE, options)

% OpenEphys to Kilosort (OE_to_Kilosort): SSN, fd
%
% ASSUMES directory structure is
%   INPUT: fd / RAW / RATID / SSN
%   OUTPUT fd / PROCESSED / RATID / SSN with subdirectories for KS
%
% options
%    time_alignment_fn = 'time_alignment.mat'
%    clock_tsname = 'time_aligned.dat'
%    record_node = [];
%
% Generates
% (0) Converts OE file formats to Intan file formats then
% (1) neural times file
% (2) extracts LFPs
% (3) converts raw data to kilosortable format
% (4) converts channel map to kilosortable format
% (5) creates functions to run KS in that directory
%
% ADR 2026-06 (w/ JGP)
%
% TODO: LOOP OVER AMPS

arguments
    SSN
    fd_OE = pwd;

    options.channel_map = '';
    options.time_alignment_fn = 'time_alignment.mat';
    options.clock_tsname = 'time_aligned.dat';
    options.record_node = [];
    options.port = 'OE';

    options.extract_LFPs = true;
    options.extract_KS2 = true;

    options.channels_to_use = "all";
end

% Generate directories to use
base_RAW_fd = fullfile(fd_OE,'RAW');
base_PROC_fd = fullfile(fd_OE,'PROCESSED');
this_rat = SSN(1:4);

fd_in = fullfile(base_RAW_fd, this_rat, SSN);
fd_out = fullfile(base_PROC_fd, this_rat, SSN);
fprintf('Converting %s --> %s.\n', fd_in, fd_out);

% make directories if they don't exist
assert(exist(fd_in,"dir"), "Cannot find %s.\n", base_RAW_fd);
if exist(fd_out,"dir")
    fprintf('Overwriting %s!!!\n     ', fd_out);
    if ~OK_to_continue()
        fprintf('Not OK to continue.  Exiting function.\n')
        return;
    end
else
    fprintf("mkdir %s.\n", fd_out);
    mkdir(fd_out);
end

% -------------------------
% (0) get fs
[J, fd_OE] = OE_ReadOEbin(fullfile(fd_in, options.record_node));
fs = J.continuous.sample_rate;

%--------------------------
% (1) get mmap data
D = OE_ReadContinuous(fd_OE, mmap=true);

%%--------------
% (1) Write neural times file
time_file = OE_WriteNeuralTimesFile( ...
    fullfile(fd_in, options.time_alignment_fn), ...
    fullfile(fd_out, options.clock_tsname), ...
    D);

%%---------------
% (2) extract LFPs
if options.extract_LFPs
    OE_ExtractLFPs(fd_OE, fd_out, SSN, fs, J, time_file = time_file, port = options.port, ...
        channels=options.channels_to_use);
end

%%----------------
if options.extract_KS2

    % --------------------------
    % (0) get channel map
    if isempty(options.channel_map)
        chanmap_json_fn = FindFile('*.json', CheckSubdirs=false, StartingDirectory=fd_in);
    else
        chanmap_json_fn = options.channel_map;
        assert(exist(chanmap_json_fn, "file"));
    end

    % (3) extract KS2
    port_fd = fullfile(fd_out, options.port);
    if ~exist(port_fd, "dir"), mkdir(port_fd); end

    ks_fn = sprintf('%s-KilosortRaw-%s.dat', SSN, options.port);
    if streq(options.channels_to_use, "all")
        copyfile(D.data.Filename, fullfile(port_fd, ks_fn));
    else
        OE_KS_select_files(D, fullfile(port_fd, ks_fn), options.channels_to_use);
    end

    % (4) Write kilosort_channel_map
    [~,ks_ch_fn,~] = fileparts(chanmap_json_fn);
    ks_chanmap_fn = sprintf('%s-KS.mat', ks_ch_fn);
    Write_KS_channel_map(chanmap_json_fn, fullfile(port_fd, ks_chanmap_fn));

    % (5) Create Run_KS2 function
    config_fn = 'config_KS2_CCD';

    run_ks2_base_func = which('Run_KS2_base');
    L = readlines(run_ks2_base_func);
    run_ks2_real_func = fullfile(port_fd, "Run_KS2.m");
    run_ks2_real_fid = fopen(run_ks2_real_func, 'wt');
    fprintf(run_ks2_real_fid,"function Run_KS2()\n");
    fprintf(run_ks2_real_fid,"ks_binary_fd = '%s';\n", port_fd);
    fprintf(run_ks2_real_fid,"ks_data_file = '%s';\n", ks_fn);
    fprintf(run_ks2_real_fid,"config_fn = '%s';\n", config_fn);
    fprintf(run_ks2_real_fid,"ks_channel_map = '%s';\n", ks_chanmap_fn);
    fprintf(run_ks2_real_fid,"\n\n");
    for iL = 1:length(L)
        fprintf(run_ks2_real_fid, "%s\n", L(iL));
    end
    fclose(run_ks2_real_fid);

    fprintf('%s is ready for Kilosort V2.\n', SSN)
end
end