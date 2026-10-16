function RunGauntletRR4(ratID, varargin)

% RunRobogatorRR4(ratID [in numeric form], varargin)
% currently basic behavior only 

maxTime = 3600;

FLAG_attackDay = false;

useIntan = false;
nP = 1;

lapsPreAttack = 15; %CCD added 12-24-2022
nPerAttack_first = 5; %CCD added 12-24-2022
nPerAttack_later = 25; %CCD added 12-24-2022

varargin = process_varargin(varargin);

% get rat ID
if nargin==0 || isempty(ratID)
    ratID = input('RatID [number] ?');
    ratID = str2double(ratID);
end

% create task for RR4

R = RR4.Gauntlet(ratID, 'COM3', useIntan, FLAG_attackDay, varargin{:});  
fprintf('Robogator RR4: %s\n', R.SSN);

R.maxTime = maxTime;
R.maxLaps = Inf;
R.feederIDs = [4 8]; %was [8 4] flipped for flipped maze CCD 02-06-2023
R.nP = nP;
R.homeDirectory = 'E:\';

% is today an attack day?
if FLAG_attackDay
    R.lapsPreAttack = lapsPreAttack; %CCD added 12-26-2022
    R.nPerAttack_first = nPerAttack_first; %CCD added 12-26-2022
    R.nPerAttack_later = nPerAttack_later; %CCD added 12-26-2022
end
    
% Initialize task
disp('InitializeTask [ hit a key to continue]'); pause;
R.InitializeTask;

if isfinite(R.lapsPreAttack)
    disp('Today is a robot attack day.');
    f = find(R.isAttackEnctr(1:100));
    if isempty(f)
        fprintf('No robot attacks scheduled for today.\n');
    else
        fprintf('Attacks will be on robot encounters: '); fprintf('%.0f ', f); fprintf('\n');
    end
    R.WriteMsg(sprintf('PARM lapsPreAttack %.0f', R.lapsPreAttack));
    %R.WriteMsg(sprintf('PARM pAttack %.3f', R.pAttack));
    R.WriteMsg(sprintf('PARM pAttack %.3f', R.nPerAttack_first)); %CCD added 12-24-2022
    R.WriteMsg(sprintf('PARM pAttack %.3f', R.nPerAttack_later)); %CCD added 12-24-2022
else
    disp('Today is NOT an attack day.');
    R.WriteMsg('PARM not attack day');
end

R.saveParms(sprintf('%s-parms.mat', R.SSN), nP, FLAG_attackDay, lapsPreAttack, nPerAttack_first, nPerAttack_later); %CCD added 12-24-2022 deleted pAttack

% go!
disp('RunTask [ hit a key to continue]'); pause;
R.RunTask;

% Close it down
disp('Done!  Closing task.');
R.CloseTask;

fprintf('------------------------\n');
fprintf('Completed running %s: \n', R.SSN);
fprintf('   Total laps: %.0f\n', R.totalLaps);
fprintf('   Total robot encounters: %.0f\n', R.totalAttackEnctr);
fprintf('   Total pellets: %.0f\n', R.totalPellets);
fprintf('   Food received: %.3f\n', R.totalPellets * R.pelletSize);
fprintf('   Total attacks: %.0f\n', length(R.attacks));
fprintf('------------------------\n');
