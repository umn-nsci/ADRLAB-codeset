function [Arrive, validF] = FindArriveFeeder(v, Ft, varargin)

% FindArriveFeeder
% INPUTS: v = velocity (tsd), Ft = FeederFireTimes
% OUTPUTS: Arrive = times arriving after FeederFireTimes
% PARAMETERS: stopVelThreshold, runVelThreshold, minVelTime
%
% ALGORITHM:
% arrive is time when velocity next hits 0,
% depart is when  velocity is > 0 for longer than minVelTime s
% validF is boolean if found an Arrive/Depart pair for that F

stopVelThreshold = 25;
runVelThreshold = 200;
minVelTime = 2;

process_varargin(varargin);
v = v.removeNaNs;

vD = v.data;
vT = v.range;

nFT = length(Ft);

Arrive = nan(nFT,1);
validF = false(nFT,1);

for iF = 1:nFT
    
    f = find(vD < stopVelThreshold & vT > Ft(iF), 1, 'first');
    if isempty(f) % no more arrivals
        break;
    end
    Arrive(iF) = vT(f);
   
end