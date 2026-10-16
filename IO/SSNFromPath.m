function [ssn] = SSNFromPath( target_path )
% Get the name of the bottom-level directory of a path
%   which is presumably the SSN of the data directory we are 
%   working in. 
% By default, the directory name will be 'shrunk' to the expected format
%   if possible. 
%   e.g. R296-2014-07-20-noise-sorted -> R296-2014-07-20

    if exist(target_path,'dir')
        target_path = target_path;
        file = 'None';
    elseif exist(target_path,'file')
        [target_path, file] = fileparts(target_path); % Pull the parent directory
    end
    
    % If there is a directory, use that for parsing
    if ~isempty(target_path)
        s_unix = split(target_path, '/');
        s_windows = split(target_path, '\');
        if size(s_unix, 1) > size(s_windows, 1)
            s = s_unix;
        else
            s = s_windows;
        end
        ssn = s{end};
        if strcmp(ssn, '')
            ssn = s{end - 1};
        end
    else % Otherwise, fall back on the file included
        ssn = file;
    end

    matches = regexp(ssn, '(R[0-9]+-[0-9]+-[0-9]+-[0-9]+)', 'match');
    if numel(matches) == 0
        fprintf('SSNFromTargetDir: Did not get a properly formatted SSN from the path. dir="%s", ssn="%s"', target_path, ssn);
    else
        ssn = matches{1};
    end
end