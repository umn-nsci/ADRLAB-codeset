function CopyBehavior(fc, fd_out, options)

% CopyBehavior: fd_in, fd_out
% copies keys, vt, and taskdata
%
% INPUTS
%    fc - a cell array of SSN directories
%    fd_out - top directory to build RAT/SSN under
%       assumes is structured fd_in/RAT/SSN...
%
% OPTIONS
%   keys_glob
%   taskdata_glob
%   vt_glob

arguments
    fc {cell}
    fd_out {string,char}
    options.keys_glob = '*keys.m'
    options.taskdata_glob = '*TaskData.mat'
    options.vt_glob = '*vt.mat'
end

for iC = 1:length(fc)
    [fd, SSN] = fileparts(fc{iC});
    [fd, RAT] = fileparts(fd);
    fprintf('%s\n', SSN);
    
    fd0 = fc{iC};
    fd1 = fullfile(fd_out, RAT, SSN);
    if ~exist(fd1, 'dir')
        mkdir(fd1);
    end
     
    copy_one(options.keys_glob);
    copy_one(options.vt_glob);
    copy_one(options.taskdata_glob);
end

    function copy_one(glob)
    fn = FindFile(glob, 'StartingDirectory', fd0);
    [~,fn,xt] = fileparts(fn);
    copyfile(fullfile(fd0, [fn xt]), fullfile(fd1, [fn xt]));
    end

end


    