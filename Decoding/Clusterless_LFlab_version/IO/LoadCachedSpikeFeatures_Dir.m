function [ features, returned_features ] = LoadCachedSpikeFeatures_Dir( target_dir, search_str, requested_features )
    % Targets a single day recording folder 
    % Attempts to read multifile cached spike features (a file per sensor)
    %   in the target directory using search string. If no matches are found
    %   it will silently fail and return empty cell arrays
    %
    % requested_features is a cell array of feature names to check for
    %   if not empty, the requested features will be checked for in the
    %   metadata of the first file match. If features are missing, the
    %   function will return empty cell arrays
    %
    % Returns 
    %    a cell array of length n-sensors with two items:
    %       the original number id of the sensor
    %       a feature data tsd that is (n-spikes) x (n-features * n-channels)
    %    a cell array of feature names from the metadata of the first feature file

    % Default search string
    if ~exist('search_str', 'var') || isempty(search_str)
        search_str = '*features*';
    end

    check_correct_features = false;
    % If features are requested, check for the correct set
    if exist('requested_features', 'var') && ~isempty(requested_features)
        check_correct_features = true;
    end
    
    features = {};
    returned_features = {};

    % A function to get all files in a directory matching a string
    get_files = @(dirName, strSearch) dir( fullfile(dirName, strSearch) );
    
    feature_files = get_files(target_dir, search_str);

    if isempty(feature_files), return; end

    peek = load(fullfile(feature_files(1).folder, feature_files(1).name));
    peek_features = peek.metadata.feature_names;
    if check_correct_features && ~all(ismember(peek_features, requested_features))
        disp('Cached features exist but are not a matching set. The features will be recalculated.')
        return;
    end

    % Setup the output
    features = cell(numel(feature_files), 1);

    for i=1:numel(feature_files)
        raw_data = load(fullfile(feature_files(i).folder, feature_files(i).name));
        feature_data_tsd = tsd(raw_data.time, raw_data.data);
        if isfield(raw_data.metadata, 'sensor_number')
            sensor_number = raw_data.metadata.sensor_number;
        else
            sensor_number = 0;
        end
        if isfield(raw_data.metadata, 'sensor_type')
            sensor_type = raw_data.metadata.sensor_type;
        else
            sensor_type = 'Unknown';
        end
        if isfield(raw_data.metadata, 'cell_ids')
            cell_ids = raw_data.metadata.cell_ids;
        else
            cell_ids = [];
        end
        features{i} = {sensor_type, sensor_number, feature_data_tsd, cell_ids};
    end

    returned_features = peek_features;
end
