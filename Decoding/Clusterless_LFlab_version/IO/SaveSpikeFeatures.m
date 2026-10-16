function [fpath] = SaveSpikeFeatures( target_dir, sensor_features, feature_names, record_sort_type, file_name )
% Save spike features to a target directory as a single HDF5 file
% Spike features should be passed as a cell array of sensors
% Each sensor contains a cell array of sensor type, number, and spike feature data e.g.
%	{
%		{'Si', '17', tsd(spike_times, spike_features)},
%		{Empty, Empty, Empty},
%		{'TT', '21', tsd(spike_times, spike_features)}
%	}
%
% Optionally, a fourth field of cell_ids can be included indicating which
%   cell the spike came from, e.g. {'TT', '21', tsd(spike_times, spike_features), cell_id_vector}
%   this will be stored in the metadata field
%
% Note that empty fields are allowed and will be skipped

% feature_names is an optional field which will be saved as global metadata to the file, a cell array of spike features used is recommended

if ~exist('file_name', 'var') || isempty(file_name)
	file_name = 'spike_features';
end

% Load the sensor features if not supplied
if ~exist('sensor_features', 'var') || isempty(sensor_features)
    [sensor_features, feature_names] = AutoExtractSpikeFeatures_Dir(target_dir);
end

if ~exist('feature_names', 'var') || isempty(feature_names)
    feature_names = 'None';
end

if ~exist('record_sort_type', 'var') || isempty(record_sort_type)
    record_sort_type = 'None';
end

sf = sensor_features(~cellfun('isempty', sensor_features));
sf = vertcat(sf{:});

metadata.feature_names = feature_names;
metadata.record_sort_type = record_sort_type;
if size(sf, 2) > 3 && length(vertcat(sf{:, 4})) > 0
    metadata.cell_ids = sf(:, 4);
end

if ~exist(fileparts(file_name), 'dir')
    fpath = fullfile(target_dir, file_name);
else
    fpath = file_name;
end

SaveNamedTSDs_HDF5(sf(:,3), cellstr([vertcat(sf{:,1}), vertcat(sf{:, 2})]), fpath, metadata);
end

