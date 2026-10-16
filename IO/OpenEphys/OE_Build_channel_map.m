function OE_Build_channel_map(probe_name, fd_OE, options)

% OE_Build_channel_map(probe_name, port, options)
% probe_name = base to build from
% fd_OE = top of OE directory
% options:
%   connected (asusmes true)
%   probe_base_directory 
%   fn_out

arguments    
    probe_name
    fd_OE

    options.connected = true;
    options.probe_base_directory = fullfile(fileparts(which('/Intan_to_Kilosort')), 'ChannelMaps');
    options.fn_out = sprintf('OE-%s.json', probe_name);
end

% get basemap
J = Read_JSON_Channel_Map(fullfile(options.probe_base_directory, [probe_name '.json']));
nCh = numel(J.shank_map);

% get OE data
[JOE, fd_OE] = OE_ReadOEbin(fd_OE);
assert(JOE.continuous.num_channels == nCh);

% fs raw
J.fs_raw = JOE.continuous.sample_rate;

% port
J.port = 'OE';

% probe name
J.probe_name = probe_name;

% connected
if size(options.connected)==1
    J.connected = repmat(options.connected, nCh,1);
else
    J.connected = options.connected;
end

% write JSON channel map
Write_JSON_Channel_Map(options.fn_out, J);