function [ number, type, extension ] = SensorNumberFromFilename( filename )
    % Given a filename attempt to extract the sensor number, type (TT or Si) and 
    % file extension using a regular expression
    %
    % Assumes filename follows ADRLAB convention: 
    %   SSN-SS##.ext
    %   R296-2014-07-20-TT02.ntt
    
    % Match usinga  regexp of sensor type, then number, then file extension
    reg_pattern = ['(TT|Si)' '-?' '([0-9]*)' '\.(.*)'];
    [tokens, matches] = regexp(filename, reg_pattern, 'tokens', 'match');
    
    if numel([matches{:}]) == 0 || numel(tokens) == 0
        error('Could not get sensor number');
    end
    
    % Get tokens from the first match
    tokens = tokens{1};
    
    if numel(tokens) < 3
        error('Wrong number of tokens returned by match');
    end
    
    number = tokens{2};
    type = tokens{1};
    extension = tokens{3};

end

