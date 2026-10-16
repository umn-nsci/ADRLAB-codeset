function Intan_to_Kilosort(SSN, fd, options)

% Intan_to_Kilosort: SSN, fd
%
% ASSUMES directory structure is
%   INPUT: fd / RAW / RATID / SSN
%   OUTPUT fd / PROCESSED / RATID / SSN with subdirectories for KS
%
% options
%    clock_clk_fn = 'board-DIGITAL-IN-00.dat'
%    clock_data_fn = 'board-DIGITAL-IN-01.dat'
%    clock_tsname = 'time_aligned.dat'
%    clock_get_time = true
%    intan_fs = 30000
%    channel_map = {}
%
% Generates
% (1) neural times file
% (2) extracts LFPs
% (3) converts raw data to kilosortable format
% (4) converts channel map to kilosortable format
% (5) creates functions to run KS in that directory
%
% ADR 2024-09 (w/ CCD)
% ADR 2025-07 (w/ JGP, added WriteSyncedNeuralTimes2, using time_alignment_fn)
%    note backward compatibility maintained

arguments
    SSN;
    fd = pwd;

    options.time_alignment_fn = 'time_alignment.mat';  % if this exists, use WriteSyncedNeuralTimes2

    options.clock_clk_fn = 'board-DIGITAL-IN-00.dat';
    options.clock_data_fn = 'board-DIGITAL-IN-01.dat';
    options.clock_tsname = 'time_aligned.dat';
    options.clock_get_time = true;
    options.intan_fs = [];
    options.channel_map = {};

    options.extract_lfps = true;
    options.extract_ks2 = true;

    options.config = 'config_KS2_CCD';
end

base_RAW_fd = fullfile(fd,'RAW');
base_PROC_fd = fullfile(fd,'PROCESSED');

%%-------------
% Generate directories to use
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

%%--------------
% (0) get fs
if ~isempty(options.intan_fs)
    intan_fs = options.intan_fs;
else
    if ~exist(fullfile(fd_in, "rhd2000.mat"), "file")
        Intan_RHD2000_to_MATLAB(fn_in=fullfile(fd_in, "info.rhd"))
    end
    rhd = load(fullfile(fd_in, "rhd2000.mat"));
    intan_fs = rhd.frequency_parameters.amplifier_sample_rate;
end


%%--------------
% (1) Write neural times file
% WriteSyncedNeuralTimesFile(clkFname, dataFname, TSname, GetTime, varargin)
% goes into topline PROCESSED DIRECTORY

if exist(fullfile(fd_in, options.time_alignment_fn), 'file')
    fprintf('Syncronizing times with time_alignment_file: %s\n', fullfile(fd_in, options.time_alignment_fn));
    WriteSyncedNeuralTimesFile2(...
        fullfile(fd_in, options.time_alignment_fn), ...
        time_fn = fullfile(fd_in, 'time.dat'), ...
        fs = intan_fs, ...
        fn_out = fullfile(fd_out, options.clock_tsname));
else
    fprintf('Syncronizing times with bar codes: %s & %s.\n', fullfile(fd_in, options.clock_clk_fn), fullfile(fd_in, options.clock_data_fn));
    WriteSyncedNeuralTimesFile(...
        fullfile(fd_in, options.clock_clk_fn), ...
        fullfile(fd_in, options.clock_data_fn), ...
        fullfile(fd_out, options.clock_tsname), ...
        options.clock_get_time, ...
        'fs', intan_fs);
end

% Loop over amps - find amp names
if options.extract_lfps || options.extract_ks2
    amp_fns = FindFiles('amp-*.dat', 'StartingDirectory', fd_in);
    [~,amp_fns] = cellfun(@fileparts, amp_fns, 'UniformOutput',false);
    amp_fns = cellfun(@(x)x(1:5), amp_fns, 'UniformOutput',false);
    amp_fns = unique(amp_fns);
    fprintf("Looping over amps: "); cellfun(@(x)fprintf('%s ', x), amp_fns); fprintf("\n");

    for iAmp = 1:length(amp_fns) %CCD changed, :length(amp_fns) was commented out
        this_amp = amp_fns{iAmp};
        this_port = this_amp(end);

        %--------------
        chanmap_glob = sprintf('%s-*map.json', this_amp);
        chanmap_fn = FindFile(chanmap_glob, 'StartingDirectory', fd_in);
        if exist(chanmap_fn, "file")
            fprintf('Found channel map: %s.\n', chanmap_fn);
        else
            error("No channel map (%s) found for amp: %s.\n", chanmap_fn, this_amp);
        end

        %%--------------
        % (2) Extract LFPs
        % goes into topline directory

        if options.extract_lfps
            Extract_LFPs(fd_in, fd_out, ...
                fullfile(fd_out, options.clock_tsname), ...
                SSN, this_amp, intan_fs, 'chanmap_fn', chanmap_fn);
        end

        if options.extract_ks2
            %%--------------
            % make directory for amp
            amp_fd = fullfile(fd_out, this_amp);
            if ~exist(amp_fd, "dir"), mkdir(amp_fd); end

            %%--------------
            % (3) Convert raw data to kilsort format
            % into subdirectory for amp
            ks_fn = sprintf('%s-KilosortRaw-%c.dat', SSN, this_port);
            Convert_Intan_RawData_to_KiloSort(fd_in, fullfile(amp_fd, ks_fn), this_port, chanmap_fn);

            %%--------------
            % (4) Write kilosort channel map
            [~,ks_ch_fn,~] = fileparts(chanmap_fn);
            ks_chanmap_fn = sprintf('%s-KS.mat', ks_ch_fn);

            Write_KS_channel_map(chanmap_fn, fullfile(amp_fd, ks_chanmap_fn));

            %%--------------
            % (5) Create Run_KS2 function
            config_fn = 'config_KS2_CCD';

            run_ks2_base_func = which('Run_KS2_base');
            L = readlines(run_ks2_base_func);
            run_ks2_real_func = fullfile(amp_fd, "Run_KS2.m");
            run_ks2_real_fid = fopen(run_ks2_real_func, 'wt');
            fprintf(run_ks2_real_fid,"function Run_KS2()\n");
            fprintf(run_ks2_real_fid,"ks_binary_fd = '%s';\n", amp_fd);
            fprintf(run_ks2_real_fid,"ks_data_file = '%s';\n", ks_fn);
            fprintf(run_ks2_real_fid,"config_fn = '%s';\n", config_fn);
            fprintf(run_ks2_real_fid,"ks_channel_map = '%s';\n", ks_chanmap_fn);
            fprintf(run_ks2_real_fid,"\n\n");
            for iL = 1:length(L)
                fprintf(run_ks2_real_fid, "%s\n", L(iL));
            end
            fclose(run_ks2_real_fid);

            fprintf('%s : %s is ready for Kilosort V2.\n', SSN, this_amp)
        end
    end
end

fprintf('------------- DONE --------------\n');