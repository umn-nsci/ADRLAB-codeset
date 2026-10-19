function RunLR0(ratID, contingency, options)

arguments
    ratID
    contingency

    options.maxTime = 1800;
    options.nP = 2;
    options.useIntan = false;
    options.homeDirectory = 'E:\'    
end

% clear stuff first
ADRLAB_Video.ResetCamera
ArduinoFeederControl.ClearSerialObjects
set(0,'DefaultFigureWindowStyle','normal') % don't dock windows

% create task for RR4
TASK = RR2.LR0(ratID, contingency, ...
    useIntan = options.useIntan, ...
    maxTime = options.maxTime, ...
    nP = options.nP, ...
    homeDirectory = options.homeDirectory);

today = strrep(strrep(datestr(datetime), ':', '-'), ' ', '-');
newDir = fullfile('D:',TASK.SSN,today);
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

fprintf('------------------------\n');
fprintf('Completed running %s: \n', TASK.SSN);
fprintf('   Total laps: %.0f\n', TASK.totalLaps);
fprintf('   Total pellets: %.0f\n', TASK.totalPellets);
fprintf('   Food received: %.3f\n', TASK.totalPellets * TASK.pelletSize);
fprintf('------------------------\n');