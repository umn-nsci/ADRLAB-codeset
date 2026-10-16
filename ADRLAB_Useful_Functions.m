function ADRLAB_Useful_Functions()
%
% Assigns useful functions to the caller workspace.
% 
% sq = @squeeze;
% c2m = @cell2mat
% notempty = @(x)~isempty(x);
% randorder = @(x)x(randperm(numel(x)))

assignin('caller','sq',@squeeze);
assignin('caller','c2m',@cell2mat);

assignin('caller','notempty',@(x)~isempty(x));
assignin('caller', 'randorder', @(x) x(randperm(numel(x))));

% to set the default text interpreter to none
set(0, 'DefaultTextInterpreter', 'none')
set(0, 'DefaultLegendInterpreter', 'none')
set(0, 'DefaultAxesTickLabelInterpreter', 'none')

% dock and undock windows
assignin('caller', 'dock_windows', @()set(0,'DefaultFigureWindowStyle','docked'));
assignin('caller', 'undock_windows', @()set(0,'DefaultFigureWindowStyle','normal'));