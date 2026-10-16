function PythonifyKeys(fnIn)
    [fd,keysfn,xt] = fileparts(fnIn);
    jsonout = fullfile(fd, [keysfn, '.json']);

    pushdir(fd);
    if evalKeys_isFunction(keysfn)
        readFile = fullfile(fd, [keysfn, xt]);
        ExpKeys = feval(readFile);
    else
        eval(keysfn);
    end
    popdir;

    % Modify the ExpKeys entry for tracking so that it uses a .csv
    %  instead of the .mat file.
    ExpKeys.TrackingFile = strrep(ExpKeys.TrackingFile, '-vt.mat', '-vtpy.csv');
    
    % Pretty print if possible - This is my best guess at the verrsion 
    %  change because the Matlab documentation doesn't specify when 
    %  jsonencode's behavior changed.
    if verLessThan('matlab', '9.8')
        txt = jsonencode(ExpKeys, 'ConvertInfAndNaN', false);
    else
        txt = jsonencode(ExpKeys, 'PrettyPrint', true);
    end
    
    fp = fopen(jsonout, 'wt');
    fprintf(fp, txt);
    fclose(fp);
end