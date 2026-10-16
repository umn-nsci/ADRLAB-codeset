function [NewST, validSpikes] = checkSpikesForViability(ST,minISI,varargin)

% Inputs
% ST - Spikes times for a given clustered cell
% minISI - Minimum ISI window (assumed to be in the same units as the
%       input ST). For any groups of spikes that occur within the minISI window,
%       only the spike time from the first,last,or middle spike will be retained.
%
% spikeToUse - Which spike in the run of things too close do you want
%       ('First' 'Last' 'Middle' 'None')
%
%
% Ouptut
% NewST - List of STs with any spikes identified as invalid removed. This
%       will be a vector of: length(ST) - #invalid spikes
% validSpikes - Logical corresponding to the original input spike times of
%       which spikes are valid based on the minISI

% GWD March 2020


spikeToUse = 'First';
process_varargin(varargin);

validSpikes = true(1,length(ST));

ISI = [inf; diff(ST)];
tooClose = ISI<minISI; % Which spikes did not have a long enough ISI

if sum(tooClose) == 0 % There are no spikes that are too close
    NewST = ST(validSpikes);
    return
end

switch spikeToUse
    case 'First'
        validSpikes(tooClose) = false;  
        
    case 'Middle'
        bounds = continuousRunsOfTrue(tooClose);
        tooClose(bounds(:,1)-1) = true; % Initial spike is part of the run
        tooClose(floor(median(bounds,2))) = false; % Keep the middle of the run
        
        validSpikes(tooClose) = false;  
        
    case 'Last'
        bounds = continuousRunsOfTrue(tooClose);
        tooClose(bounds(:,1)-1) = true; % Initial spike is part of the run        
        tooClose(bounds(:,2)) = false; % Keep the last of the run
        
        validSpikes(tooClose) = false; 
        
    case 'None'
        tooClose(tooClose(2:end)) = true; % Initial spike is part of the run
        validSpikes(tooClose) = false; % Trash them all.
end

NewST = ST(validSpikes);
