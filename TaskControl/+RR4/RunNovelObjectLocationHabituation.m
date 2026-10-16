function RunNovelObjectLocationHabituation(ratID, varargin)

% RunNovelObjectLocation(ratID [in numeric form], varargin)
% currently basic behavior only

sessionTimes = 10;

useIntan = false; 
process_varargin(varargin);

% get rat ID
if nargin==0 || isempty(ratID)
    ratID = input('RatID [number] ?');
    ratID = str2double(ratID);
end

% create task for RR4

R = NovelObjectLocationHabituation(ratID, 'COM3', useIntan);
fprintf('Novel Object Location RR4 Habituation: %s\n', R.SSN);

R.sessionTimes = sessionTimes;
R.InitializeTask;
R.RunTask;
R.CloseTask;

