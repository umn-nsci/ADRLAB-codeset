function RunLinearTrack(ratID, options)

arguments
    ratID

    options.maxTime = 1800;
    options.nP = 2;
    options.useIntan = false;
    options.homeDirectory = 'E:\'
    options.solar_arc = false;
end

if options.solar_arc
    LinearTrackFunc = @RR2.LinearTrack_SolarArc;
else
    LinearTrackFunc = @RR2.LinearTrack;
end

% clear stuff first
ADRLAB_Video.ResetCamera
ArduinoFeederControl.ClearSerialObjects
set(0,'DefaultFigureWindowStyle','normal') % don't dock windows

% create task for RR4
TASK = LinearTrackFunc(ratID, ...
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

