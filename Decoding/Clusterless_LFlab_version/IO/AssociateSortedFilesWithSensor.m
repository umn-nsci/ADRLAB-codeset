function [sensor_sorted_fnames] = AssociateSortedFilesWithSensor(sensor_fnames, sorted_fnames)
    % Given a cell array of sensor filenames and 'spike sorted' filenames
    %   find which sorted filenames are associated with each sensor
    % Returns a cell array of length sensor_fnames
    %   each cell containing a list of associated sensor file names
    
    display_warnings = true;
    expand_search = false; % Try a less advanced match, could result in false-positives
    
    sensor_sorted_fnames = cell(numel(sensor_fnames), 1);    % 'sorted' file names indexed by sensor

    % Associate group of 'sorted spike' files with each sensor
    for i = 1:numel(sensor_fnames)

        % Get the sensor file name stripped of extension
        [~, sensor_fname, ~] = fileparts(sensor_fnames{i});

        % Associated 'sorted spike' file name is expected to begin with tetrode
        %   name, use a regexp to match it then remove empty results
        reg_pattern = [sensor_fname '.+'];
        matches = regexp(sorted_fnames, reg_pattern, 'match');
        matches = [matches{:}];

        if numel(matches) == 0 && expand_search
            % We can try a hackier match looking for anything with TT##
            %   can't use the 'i' index since they may not be in order
            %   so try grabbing some chars off the end of the file name...
            %   and fall back to just using i
            [tt_num, status] = str2num(sensor_fname(end - 1 : end));
            if ~status, [tt_num, status] = str2num(sensor_fname(end)); end
            if ~status, tt_num = i; end

            reg_pattern = sprintf('.+(TT|Si).?%02d.+', tt_num);
            matches = regexp(sorted_fnames, reg_pattern, 'match');
            matches = [matches{:}];
        end

        % Warn on missing files
        if numel(matches) == 0 && display_warnings
            fprintf(2, 'Could not find matching sorted files for sensor %s with search "%s"\n', ...
                sensor_fname, reg_pattern);
        end

        sensor_sorted_fnames{i} = matches;

    end
end