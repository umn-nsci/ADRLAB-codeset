function [port, channel_map, sensor, headstage, fs, connected, sensorChan ,xcoords, ycoords, probeLetter] = GetChannelMap(cm_fn,varargin)

% [port, channel_map, sensor, headstage, fs, connected, sensorChan ,xcoords, ycoords, probeLetter] = GetChannelMap(cm_fn,varargin)
%
% OPTIONS
%   channel_map_type = 'file'  ('matlab', 'json')
%
% if cmt = 'file', then uses extension of cm_fn
%    '.m' --> 'matlab'
%    '.json' --> 'json'
%
% then calls Get_MATLAB_ChannelMap or Get_JSON_ChannelMap as appropriate
%
% ADR 2025-01

channel_map_type = 'file';
varargin = process_varargin(varargin);

if strcmp(channel_map_type, 'file')
    [fd,fn,xt] = fileparts(cm_fn);
    switch xt
        case '.m'
            channel_map_type = 'matlab';
        case '.json'
            channel_map_type = 'json';
    end
end

switch channel_map_type
    case 'matlab'
        [port, channel_map, sensor, headstage, fs, connected, sensorChan, xcoords, ycoords, probeLetter] = ...
            Get_MATLAB_ChannelMap(cm_fn, varargin{:});
    case 'json'
        [port, channel_map, sensor, headstage, fs, xcoords, ycoords, connected, sensorChan] = ...
            Get_JSON_Channel_Map(cm_fn, varargin{:});
    otherwise
        error('Unknown channel map type.');
end


