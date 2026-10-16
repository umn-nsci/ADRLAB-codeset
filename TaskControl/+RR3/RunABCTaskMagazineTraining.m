function TASK = RunABCTaskMagazineTraining(ratID, walk, options)
%made a copy of this folder and added it to the path
arguments
    ratID
    walk
    options.maxTime = 1800;
    options.nP = 2;
    options.nP_home = 1;
    options.useIntan = false;
    options.homeDirectory = 'E:\'
    
end

% clear stuff first
ADRLAB_Video.ResetCamera
ArduinoFeederControl.ClearSerialObjects
set(0,'DefaultFigureWindowStyle','normal') % don't dock windows

% create task for RR3
TASK = RR3.ABCTaskMagazineTraining(ratID, walk,... %added walk
    useIntan = options.useIntan, ...
    maxTime = options.maxTime, ...
    nP = options.nP,...
    nP_home = options.nP_home);

today = strrep(strrep(datestr(datetime), ':', '-'), ' ', '-');
% newDir = fullfile(options.homeDirectory,TASK.SSN,today);
newDir = fullfile(options.homeDirectory,[TASK.SSN '-' today]);
mkdir(newDir);
TASK.homeDirectory = newDir;

TASK.InitializeTask;

% go !
disp('Run Task [ hit a key to continue ]');
pause;
TASK.RunTask;

% close it down
disp('Done! Closing task.');
TASK.CloseTask;

taskName = 'ABC Task'; %bjs 2/25
behaviorFN = sprintf('%s-%s-Summary.txt', TASK.SSN, taskName); %bjs 2/25
summaryTXT = fopen(fullfile(TASK.homeDirectory, behaviorFN),'wt'); %bjs 2/25

baseFileName = sprintf('%s-%s.mat', TASK.SSN, taskName); %bjs 2/25
fullFileName = fullfile(TASK.homeDirectory, baseFileName);
save(fullFileName,"TASK")

baseFileName = sprintf('%s-%s.mat', TASK.SSN, 'walk');
fullFileName = fullfile(TASK.homeDirectory, baseFileName);
save(fullFileName,"walk")


prompt = {'Training Day', 'Rat''s weight? [G %]','Rat''s % full food? ', 'Post fed [G]'}; 
answer = inputdlg(prompt);
fprintf(summaryTXT,'------------------------\n'); %bjs 2/25
fprintf(summaryTXT,'Task %s\n',taskName); %bjs 2/25
fprintf(summaryTXT,'Training Day %s\n', answer{1}); %bjs 2/25
fprintf(summaryTXT,'Rats Weight: %s\n', answer{2}); %bjs 2/25
fprintf(summaryTXT,'Rats %% Full Food: %s\n',  answer{3}); %bjs 2/25
fprintf(summaryTXT,'Completed running %s: \n', TASK.SSN);
fprintf(summaryTXT,'   Total laps: %.0f\n', TASK.totalLaps);
fprintf(summaryTXT,'   Total pellets: %.0f\n', TASK.totalPellets);
fprintf(summaryTXT,'   Food received: %.3f\n', TASK.totalPellets * TASK.pelletSize);
fprintf(summaryTXT,'Post fed %s\n', answer{4}); %bjs 2/25
fprintf(summaryTXT,'------------------------\n');
fclose(summaryTXT); %bjs 2/25