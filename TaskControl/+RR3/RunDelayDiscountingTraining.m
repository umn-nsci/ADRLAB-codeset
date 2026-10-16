function TASK = RunDelayDiscountingTraining(ratID,DD,options)
% will need to run DD = RR3.MakeDelay
arguments
    ratID
    DD
    options.maxTime = 1800;
    options.useIntan = false;
    options.homeDirectory = 'E:\'
end

%clear stuff first
ADRLAB_Video.ResetCamera
ArduinoFeederControl.ClearSerialObjects
set(0,'DefaultFigureWindowStyle','normal') %dont doc windows

% create task for RR3
TASK = RR3.DelayDiscountingTraining(ratID,DD,...
    useIntan = options.useIntan, maxTime = options.maxTime);

today = strrep(strrep(datestr(datetime),':','-'),' ','-');
newDir = fullfile(options.homeDirectory,[TASK.SSN '-' today]);
mkdir(newDir);
TASK.homeDirectory = newDir;
TASK.InitializeTask;

%go !
disp('Run Task [hit a key to continue]');
pause;
TASK.RunTask;

%close it down
disp('Done! Closing task.');
TASK.CloseTask;

taskName = 'Delay Discounting';
behaviorFN = sprintf('%s-%s-Summary.txt',TASK.SSN,taskName);
summaryTXT = fopen(fullfile(TASK.homeDirectory,behaviorFN),'wt');
baseFileName = sprintf('%s-%s.mat',TASK.SSN, taskName);
fullFileName = fullfile(TASK.homeDirectory,baseFileName);
%save what??


prompt = {'Training Day', 'Rat''s weight? [G %]','Rat''s % full food? ', 'Post fed [G]'};
answer = inputdlg(prompt);
fprintf(summaryTXT,'------------------------\n');
fprintf(summaryTXT,'Task %s\n',taskName);
fprintf(summaryTXT,'Training Day %s\n', answer{1});
fprintf(summaryTXT,'Rats Weight: %s\n', answer{2});
fprintf(summaryTXT,'Rats %% Full Food: %s\n',  answer{3});
fprintf(summaryTXT,'Completed running %s: \n', TASK.SSN);
fprintf(summaryTXT,'   Total laps: %.0f\n', TASK.totalLaps);
fprintf(summaryTXT,'   Total pellets: %.0f\n', TASK.totalPellets);
fprintf(summaryTXT,'   Food received: %.3f\n', TASK.totalPellets * TASK.pelletSize);
fprintf(summaryTXT,'Post fed %s\n', answer{4});
fprintf(summaryTXT,'------------------------\n');
fclose(summaryTXT);



end