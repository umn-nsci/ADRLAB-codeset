function filtered_files_list = Filter_Probe(raw_files_list, fs, options)

% filtered_files_list = Filter_Probe(raw_files_list, fs, options)
%
% Filters the files in raw_files_list.
% Needs to know the fs of the recording
%
% OPTIONS: regenerate = false
%    output_directory = 'FILTERED'
%    base = 'FILT_"
%    filter_type = 'highpass2'
%
% Uses the Intan_biquad_filter
% Note: only filters forward (to match online intan)
% does not filtfilt, so is not phase invariant


arguments
    raw_files_list % for the raw file names
    fs % for filtering
    
    options.regenerate = false;
    options.output_directory = 'FILTERED';
    options.base = 'FILT_'; % can use to differentiate filtered data
    options.filter_type = 'highpass2';
end

if ~exist(options.output_directory, "dir")
    mkdir(options.output_directory);
end

% filtered file names
nF = length(raw_files_list);
filtered_files_list = cell(nF,1);
for iF = 1:nF
    [fd,fn,xt] = fileparts(raw_files_list{iF});
    filtered_files_list{iF} = fullfile(options.output_directory, [options.base fn '.dat']);
end

% for each file, load, subtract, and filter
hW = waitbar(0);
for iF = 1:nF
    if options.regenerate || ~exist(filtered_files_list{iF}, "file")
        [~,fn] = fileparts(raw_files_list{iF});
        waitbar(iF/nF, hW, fn);
        
        D = LoadIntanRaw(raw_files_list{iF});
        D1 = Intan_Biquad_Filter(D, fs=fs, filter_type = options.filter_type);
        D1 = int16(D1/0.195);  % need to convert back to intan units
        
        fp = fopen(filtered_files_list{iF}, 'w');
        fwrite(fp, D1, 'int16');
        fclose(fp);
    end
end
delete(hW);

end





