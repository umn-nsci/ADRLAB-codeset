function Build_channel_map(probe_name, port, options)

% Build_channel_map(probe_name, port, options)
% probe_name = base to build from
% port - letter describing port
% options:
%   connected (asusmes true)
%   probe_base_directory 
%   fn_out

arguments    
    probe_name
    port

    options.fs = [];
    options.rhd2000 = 'rhd2000.mat';
    options.connected = true;
    options.probe_base_directory = fullfile(fileparts(which('/Intan_to_Kilosort')), 'ChannelMaps');
    options.fn_out = sprintf('amp-%c-%s.json', port, probe_name);
end

% get basemap
J = Read_JSON_Channel_Map(fullfile(options.probe_base_directory, [probe_name '.json']));
nCh = numel(J.shank_map);

% fs raw
if ~isempty(options.fs)
    J.fs_raw = options.fs;
else
    if exist(options.rhd2000, 'file')
        rhd = load(options.rhd2000);
        J.fs_raw = rhd.frequency_parameters.amplifier_sample_rate;
    else
        error('Unknown raw fs.');
    end
end

% port
J.port = port;

% probe name
J.probe_name = probe_name;

% fnames_raw
J.fnames_raw = cell(nCh,1);
for iCh = 1:nCh
    J.fnames_raw{iCh} = sprintf('amp-%c-%03d.dat', port, iCh-1);
end

% connected
if size(options.connected)==1
    J.connected = repmat(options.connected, nCh,1);
else
    J.connected = options.connected;
end

% write JSON channel map
Write_JSON_Channel_Map(options.fn_out, J);