function SaveSpikeFeatures_Multifile( target_dir, sensor_features, feature_names, record_sort_type, filename_prefix )
% Save spike features to a target directory as a HDF5 file per sensor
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
% Note that empty fields are allowed and will be skipped


% feature_names is an optional field which will be saved as metadata to the file, a cell array of spike features used is recommended
% filename_prefix is an optional field which describes the filename to which the sensor number will be appended

if ~exist('filename_prefix', 'var') || isempty(filename_prefix)
	filename_prefix = 'features-S';
end

% Load the sensor features if not supplied
if ~exist('sensor_features', 'var') || isempty(sensor_features)
    [sensor_features, feature_names] = AutoExtractSpikeFeatures_Dir(target_dir);
end

if ~exist('record_sort_type', 'var') || isempty(record_sort_type)
    record_sort_type = 'None';
end

if ~exist('feature_names', 'var') || isempty(feature_names)
    feature_names = 'None';
end


metadata.feature_names = feature_names;
metadata.record_sort_type = record_sort_type;

% Save each sensor feature, skipping empty cells
for i=1:numel(sensor_features)
    sf = sensor_features{i};
    if isempty(sf), continue; end 
    
    metadata.sensor_type = sf{1};
    metadata.sensor_number = sf{2};
    
    if length(sf) > 3
        metadata.cell_ids = sf{4};
    end

    fname = [filename_prefix sf{1} sf{2}];
    fpath = fullfile(target_dir, fname);
    SaveTSD_HDF5(sf{3}, fpath, metadata);
end

