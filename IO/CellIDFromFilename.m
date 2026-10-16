function [ cell_id, sensor_number, type, extension ] = CellIDFromFilename( filename )
    % Given a filename specifying cell data attempt to extract the sensor number, 
    % type (TT or Si), file extension, and cell id using a regular expression
    %
    % Assumes filename follows ADRLAB convention: 
    %   SSN-SS##_CELL#.ext
    %   R296-2014-07-20-TT11_08.t

    % Match usinga  regexp of sensor type, then number, then file extension
    reg_pattern = ['(TT|Si)' '-?' '([0-9]*)' '\_' '([0-9]*)' '\.(.*)'];
    [tokens, matches] = regexp(filename, reg_pattern, 'tokens', 'match');
    
    if numel([matches{:}]) == 0 || numel(tokens) == 0
        error(['Could not get cell id from ' filename]);
    end
    
    % Get tokens from the first match
    tokens = tokens{1};
    
    if numel(tokens) < 4
        error('Wrong number of tokens returned by match');
    end
    
    cell_id = str2num(tokens{3});
    sensor_number = str2num(tokens{2});
    type = tokens{1};
    extension = tokens{4};

end

