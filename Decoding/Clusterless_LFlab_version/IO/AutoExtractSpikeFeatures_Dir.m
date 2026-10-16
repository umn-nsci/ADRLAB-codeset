function [ features, returned_features ] = AutoExtractSpikeFeatures_Dir( target_dir, feature_names, cache, rec_type )
    % Targets a single day recording folder 
    % Attempts to 
    %   - Automatically infer the type of sensor and sorted files using the SearchSensorAndSortedFiles function
    %   - Isolates the sorted spikes and gets times/waveforms
    %   - Uses MClust to extract spike features from the waveforms
    % See SpikeFeatures_MClust for the full list of available features
    % If cache is true (false by default), the features will be saved to files and loaded from there on future calls
    %   the cached feature files will be checked for the proper features and will be recalculated if not matching
    %   if cache == -1 then the cached files will be ignored and new cache files will be written

    % Returns a cell array of length n-sensors with two items:
    %    the original number id of the sensor
    %    a feature data tsd that is (n-spikes) x (n-features * n-channels)
    
    % Default features
    if ~exist('feature_names', 'var') || isempty(feature_names)
        feature_names = {'Peak6to11', 'EnergyD1', 'Energy'};
    end

    % By default, do not cache the spike features
    if ~exist('cache', 'var') || isempty(cache)
        cache = false;
    end

    if ~exist('rec_type', 'var') || isempty(rec_type)
        rec_type = 'auto';
    end

    % Build a prefix for the features file
    features_prefix = [SSNFromPath(target_dir) '-features-'];

    if cache && cache ~= -1
        search_str = ['*' features_prefix '*.mat'];
        [features, returned_features] = LoadCachedSpikeFeatures_Dir( target_dir, search_str, feature_names );
        if size(returned_features, 2) == size(feature_names, 2)
            fprintf('AutoExtractSpikeFeatures_Dir :: Successfully read cached features\n')
            return;
        end
    end

    % Get the recording files
    [sensor_files, sorted_files, rec_type] = SearchSensorAndSortedFiles(target_dir, rec_type);
    
    % Extract file names and associate a set of sorted spike files 
    % with the original sensor recordings if there are sorted files
    sensor_fnames = { sensor_files.name };
    if ~isempty(sorted_files)
        sorted_fnames = { sorted_files.name };
        sensor_sorted_fnames = AssociateSortedFilesWithSensor(sensor_fnames, sorted_fnames);
    else
        % If there are no sorted files, create an empty cell array
        sensor_sorted_fnames = cell(numel(sensor_fnames), 1);
    end
    
    
    
    % Setup the output
    features = cell(numel(sensor_fnames), 1);
    
    for i = 1:numel(sensor_fnames)

        sensor_path = fullfile(target_dir, sensor_fnames{i});
        sorted_paths = fullfile(target_dir, sensor_sorted_fnames{i});
        
        times = []; waveforms = [];
        
        loading_engine = str2func(['LoadSpikeWaveforms_' rec_type]);
        
        if nargout(loading_engine) == 3
            [times, waveforms, cell_ids] = loading_engine(sensor_path, sorted_paths);
        elseif nargout(loading_engine) == 2
            [times, waveforms] = loading_engine(sensor_path, sorted_paths);
            cell_ids = [];
        else
            error('AutoExtractSpikeFeatures_Dir :: Unknown signature for loading engine, does not return the proper amount of arguments')
        end
        
        if isempty(times) || isempty(waveforms)
            continue % Skip empty sensors
        end

        % Extract the spike features
        feature_data = SpikeFeatures_MClust(times, waveforms, feature_names);
        feature_data_tsd = tsd(times, feature_data);
        
        [num, type] = SensorNumberFromFilename(sensor_fnames{i});
        features{i} = {type, num, feature_data_tsd, cell_ids};

    end

    if cache
        SaveSpikeFeatures_Multifile(target_dir, features, feature_names, rec_type, features_prefix)
    end
   
    returned_features = feature_names;
end