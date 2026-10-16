function [port, channel_map, sensor, headstage, fs, xcoords, ycoords, connected, sensorChan] = Get_JSON_Channel_Map(ChannelMapFile)

% Reads an OLC version JSON channel map
% Written by Ugurcan Mugan 2024
%
% ADR 2026 - changed to use shankmap rather than raw files to get num channels

chanMapData = Read_JSON_Channel_Map(ChannelMapFile);

fs = chanMapData.fs_raw;

nChan = numel(chanMapData.shank_map);
nSens = size(chanMapData.shank_map, 1);

port = chanMapData.port;
port = repmat(port, 1, nChan);
headstage = ones(1, nChan);

if isfield(chanMapData, 'fnames_raw')
    channel_map = cellfun(@(cc)  str2num(regexprep(cc, {'\D*([\d\.]+\d)[^\d]*', '[^\d\.]*'}, {'$1 ', ' '})), ...
        chanMapData.fnames_raw)';
else
    channel_map = (1:nChan)'-1;  % count from 0
end

xcoords = chanMapData.geometry(:, 1)';
ycoords = chanMapData.geometry(:, 2)';

sensor = nan(1, nChan);
sensorChan = nan(1, nChan);

[sensor, sensorChan] = arrayfun(@(cc) find(chanMapData.shank_map == channel_map(cc)), 1:nChan);

connected = chanMapData.connected';

