function RG_ConvertTaskFile(varargin)

% Converts a task file generated for Robogator from RR4 (.txt) to a task file (.mat)
%
% Call as either
%    RG_ConvertTaskFile(fnIN, fnOUT) : fnIN --> fnOUT
%    RG_ConvertTaskFile(cwd) : FindFile('*behavior.txt') --> ...behavior.mat
%    RG_ConvertTaskFile() : uses pwd for cwd

switch (nargin)
    case 2 %    RG_ConvertTaskFile(fnIN, fnOUT) : fnIN --> fnOUT
        fnIN = varargin{1};
        fnOUT = varargin{2};
    case 1 %    RG_ConvertTaskFile(cwd) : FindFile('*behavior.txt') --> ...behavior.mat
        fnIN = FindFile('*behavior.txt',varargin{1});
        [fd,fn,xt] = fileparts(fnIN);
        fnOUT = fullfile(fd, [fn '.mat']);
    case 0
        fnIN = FindFile('*behavior.txt');
        [fd,fn,xt] = fileparts(fnIN);
        fnOUT = fullfile(fd, [fn '.mat']);
    otherwise
        error('Unknown call structure.');
end

fprintf('Converting %s to %s\n', fnIN, fnOUT);

TaskData = ParseRobogatorOutput(fnIN);

% Save it
save(fnOUT, "TaskData");

% Report 
fprintf('Time ON track = %.4f\n', TaskData.TimeOnTrack);
fprintf('Time OFF track = %.4f\n', TaskData.TimeOffTrack);

end