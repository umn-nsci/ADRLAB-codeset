function [Depart, validF] = FindDepartFeeder(v, Ft, varargin)

% FindDepartFeeder
% INPUTS: v = velocity (tsd), Ft = Arrival times (finds first departure after each)
% OUTPUTS: Depart = times departing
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

Depart = nan(nFT,1);
validF = false(nFT,1);

for iF = 1:nFT    
    DepartHypothesis = Ft(iF)+1;
    while isnan(Depart(iF))        
        f = find(vD > runVelThreshold & vT > DepartHypothesis, 1, 'first');
        if isempty(f) % no valid depart hypotheses to end of session
            break
        else
            DepartHypothesis = vT(f);
            if all(vD((vT>DepartHypothesis) & (vT < (DepartHypothesis+minVelTime))) > runVelThreshold)
                Depart(iF) = DepartHypothesis;
                validF(iF) = true;
            end
        end
    end
end