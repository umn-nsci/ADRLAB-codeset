function OE_ExtractLFPs(fd_in, fd_out, SSN, fs, J, options)

arguments
    fd_in
    fd_out
    SSN
    fs
    J

    options.sensor = 'Si';
    options.LFP_fs = 2000;
    options.port = 'AA';
    options.time_file = 'time_aligned.dat';

    options.channels = "all"; % or list of numbers
end
   
decimation_factor = fs/options.LFP_fs;
output_base_fn = sprintf('%s-%s%s', SSN, options.sensor, options.port);
nChannels = J.continuous.num_channels;

if streq(options.channels, "all")
    options.channels = 1:nChannels;
end
nChannels2lfp = length(options.channels);

lfp_fn_out = cell(nChannels2lfp,1);
write_time_file = false;

hW = waitbar(0, 'Extracting LFPs');
for iCh = 1:nChannels2lfp
    waitbar(iCh/nChannels2lfp, hW);
    lfp_fn_out{iCh} = sprintf('%s-%03d.lfp', output_base_fn, options.channels(iCh));
    S = OE_ReadContinuous(fd_in, channel=options.channels(iCh));
    L = decimate(double(S.data), decimation_factor, 'fir');
    WriteIntanLfp(fullfile(fd_out, lfp_fn_out{iCh}), L);
    write_time_file = true;
end
delete(hW);

if write_time_file    
    WriteLfpTimeFile_fromLfp(fd_out, SSN, options.time_file, fullfile(fd_out, lfp_fn_out{1}));
end