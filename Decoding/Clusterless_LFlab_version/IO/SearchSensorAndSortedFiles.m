function [sensor_files, sorted_files, rec_type] = SearchSensorAndSortedFiles(target_dir, rec_type, searchext_manual)
    % Searches a recording directory for sensor files and 'spike sorting' files
    % The extensions to use for the search can be set using rec_type
    %   'auto': automatically inferred by the first one with results for both search strings
    %   'manual' pass a two item cell array of the search strings to use (see searchext struct for example)
    %   or a submember of searchext e.g. 'kilosortmclust'
    % Returns a cell array of sensor filenames and of 'spike sorting' files

    % Search extension types formatted with search strings {sensor_raw_file, sorted_times_file}
    % the order determines which wins in a tie, (top gets priority)
    % If an error like below is received, sorted_files is empty but rec_type includes sorted files
    %   Warning: Could not open tfile /run/media/mz/data/yannick/R299/R299-2014-10-26. 

    MClustSuffixes = {'*.t', '*._t', '*.t64', '*._t64'};
    searchext.Neuralynx = {'*.ntt', ''};                      % Neuralynx unsorted
    searchext.Neuralynx_MClust = {'*.ntt', MClustSuffixes};   % Neuralynx sorted with MClust
    searchext.Intan = {'*.spikes', ''};                       % Intan -> Kilosort    
    searchext.Intan_MClust = {'*.spikes', MClustSuffixes};    % Intan -> Kilosort -> MClust
    
    rec_types = fieldnames(searchext);
    
    % A function to get all files in a directory matching a string
    get_files = @(dirName, strSearch) dir( fullfile(dirName, strSearch) );
    
    if strcmp(rec_type, 'auto')
        max_score = 0;
        % Loop through all rec types and select the one with the most files found
        for i=1:numel(rec_types)
            rec_type_auto = rec_types{i};
            
            sensor_files_auto = get_files(target_dir, searchext.(rec_type_auto){1});

            sorted_search = searchext.(rec_type_auto){2};
            if iscell(sorted_search)
                sorted_files_auto = [];
                for j=1:numel(sorted_search)
                    sorted_files_auto = [sorted_files_auto; get_files(target_dir, sorted_search{j})];
                end
            elseif strcmp(sorted_search, '')
                sorted_files_auto = [];
            else
                sorted_files_auto = get_files(target_dir, sorted_search);
            end

            % Check for the best performer
            rec_type_score = numel(sensor_files_auto) + numel(sorted_files_auto);
            if rec_type_score > max_score
                max_score = rec_type_score;
                sorted_files = sorted_files_auto;
                sensor_files = sensor_files_auto;
                rec_type = rec_type_auto;
            end
        end

        if max_score == 0
            fprintf('Could not find a valid recording type. See SearchSensorAndSortedFiles.\n');
        else
            fprintf('Autodetected recording type of: %s\n', rec_type)
        end
    elseif strcmp(rec_type, 'manual')
        if ~exist('searchext_manual', 'var') 
            error('If manaual recording type is chosen, a search extension must be given.')
        end

        sensor_files = get_files(target_dir, searchext_manual{1});
        sorted_files = get_files(target_dir, searchext_manual{2});

    else
        if ~ismember(rec_type, rec_types)
            error('The given recording type of %s is not valid. The following fields are available: %s, or auto to try all types', rec_type, strjoin(rec_types, ', '))
        end
        
        sensor_files = get_files(target_dir, searchext.(rec_type){1});
        sorted_files = get_files(target_dir, searchext.(rec_type){2});
    end
end