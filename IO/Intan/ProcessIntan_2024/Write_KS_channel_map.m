function Write_KS_channel_map(chanMapIn, chanMapOut)
% Write a channel map file for Kilosort
%
% USAGE
%   WriteKiloSortChannelMap(chanMapIn, chanMapOut, fs);
%
% INPUT
%   chanMapIn - input channel map filename(in lab matlab format)
%   chanMapOut - filename to write KiloSort-formatted channel map file to
%
% OUTPUT
%   Writes the channel map file for KiloSort to chanMapOut
%
% June 2017 Brendan Hasz 
% 2024-09 ADR

% Load Intan -> TT/Si Probe channel map
[port, channel_map, sensor, headstage, fs, connected, sensor_chan, xcoords, ycoords] = GetChannelMap(chanMapIn);

% Transpose so sensors are grouped together
connected = connected';
xcoords = xcoords';
ycoords = ycoords';
shank = sensor';

% Convert to KiloSort format
chanMap = 1:numel(channel_map);
connected = connected(:);
xcoords = xcoords(:)';
ycoords = ycoords(:)';
kcoords = shank(:)';

% Save KiloSort channel map as .mat file
save(chanMapOut,'chanMap','connected','xcoords','ycoords','kcoords','fs')

end