function Extract_LFPs(fd_in, fd_out, timeFile, SSN, this_amp, intan_fs, varargin)
% Writes LFP files from raw Intan data.
%
% USAGE
%   ExtractLFPs(dirIn, dirOut, timeFile, ...
%       'OptionalInput', OptionalInputValue);
%
% INPUT
%   dirIn - directory path containing raw Intan .dat files
%   dirOut - directory path to write spikes and LFP files to
%   timeFile - filename of aligned time file
%   SSN
%   this_amp
%   intan_fs - raw sample rate
%
% OPTIONAL INPUTS:
%   sensor = 'Si'
%   LFP_fs - sampling frequency of LFP (in Hz, default = 2000)
%
% OUTPUT
%   Writes .lfp files with decimated lowpassed LFPs.
%   Numbers as SSN-[sensor][port][port]-###.lfp
%
% Mar 2017
% Brendan Hasz
% haszx010@umn.edu
% ADRLAB
% Adjusted Aug 2022 for new naming conventions GWD
% Rebuilt and renamed ADR 2024
%
% ADR 2025-01 9:30a Changed "ReadTimeFile" to "LoadIntanTime"
% ADR 2025-01 10a Changed to use timeFile_load_function (defaults to
% ReadTimeFile if aligned, else LoadIntanTime, can be passed in via
% varargin)

%% Parse optional inputs
sensor = 'Si';
LFP_fs = 2000;
chanmap_fn = '';

% need different timeFile load functions if have aligned or unaligned data
if contains(timeFile, 'aligned')
    timeFile_load_function = @ReadTimeFile;
else
    timeFile_load_function = @(tf) LoadIntanTime(tf, intan_fs);
end

process_varargin(varargin);

%% Calculate decimation factor
DF = intan_fs/LFP_fs;
    
%% Find .dat files that match this port
RAW_full_fns = FindFiles(sprintf('%s-???.dat', this_amp), 'StartingDirectory', fd_in);
port = this_amp(end);
output_base_fn = sprintf('%s-%s%c%c', SSN, sensor, port, port);

%% Get LFP for ALL channels

nChannels = length(RAW_full_fns);
fprintf('Extracting %d LFPs ...\n', nChannels);

hW = waitbar(0, 'Extracting LFPs.');
writeTimeData = false;
fn_out = cell(nChannels,1);
for iChannel = 1:nChannels

    fn_out{iChannel} = sprintf('%s-%03d.lfp', output_base_fn, iChannel);

    waitbar(iChannel/nChannels, hW, fn_out{iChannel});

    S = LoadIntanRaw(RAW_full_fns{iChannel});
    S = decimate(S, DF, 'fir');
    WriteIntanLfp(fullfile(fd_out, fn_out{iChannel}), S);
        
    writeTimeData = true;
end

%% Generate LFP time file

% If there were any valid channels (presumibly so) write the time file)
if writeTimeData
    WriteLfpTimeFile_fromLfp(fd_out, SSN, timeFile, fullfile(fd_out, fn_out{iChannel}));
%     % Read time file
%     T = timeFile_load_function(timeFile);
%     
%     % Find times of LFP samples
%     xl = linspace(1, length(T), length(S)); %noninteger indexes to sample time
%     Tl = interp1(1:length(T), T, xl); %interpolate samples
%     
%     % Write LFP time aligned
%     fileNameOut = fullfile(fd_out, [SSN '-LFPTime.dat']);
%     fid = fopen(fileNameOut, 'w');
%     fwrite(fid, Tl, 'double');
%     fclose(fid);
end

fprintf('  done.\n')
close(hW);

%% Generate updated JSON file
if ~isempty(chanmap_fn) && writeTimeData % if any valid channels
    [cm_fd, cm_fn, cm_xt] = fileparts(chanmap_fn);
    assert(strcmp(cm_xt, '.json'), 'Not a JSON channel map.');

    cm_out = fullfile(fd_out, ['LFP-', cm_fn, cm_xt]);
    fprintf('Writing channel map: %s --> %s.\n', chanmap_fn, cm_out);

    J_in = Read_JSON_Channel_Map(chanmap_fn);

    [~, RAW_fns, xt] = cellfun(@fileparts, RAW_full_fns, 'UniformOutput',false);    
    RAW_fns = cellfun(@(x,y)[x y], RAW_fns, xt, 'UniformOutput',false);

    assert(all(strcmp(RAW_fns, J_in.fnames_raw)), 'mismatched raw names');
    assert(isfield(J_in, 'geometry'), 'J_in has coords not geometry.');
        
    J_out.geometry = J_in.geometry;
    J_out.fnames_proc = fn_out;
    J_out.fnames_raw = RAW_fns;
    J_out.fs_raw = J_in.fs_raw;

    J_out.fs_proc = LFP_fs;
    J_out.amp_name = this_amp;
    J_out.port = J_in.port;
    J_out.probe_name = J_in.probe_name;
    J_out.connected = J_in.connected;

    Write_JSON_Channel_Map(cm_out, J_out);
end
