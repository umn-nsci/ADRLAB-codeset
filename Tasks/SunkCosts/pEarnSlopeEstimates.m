function slopeInvested = pEarnSlopeEstimates(pEarn,varargin)

% slopeInvested = pEarnSlopeEstimates(pEarn,varargin)
%
%this function uses a time invested X time remaining matrix of earn
%probability to estimate slopes of pEarn as a function of time remaining
%for each of X s time invested.
%
%inputs:
%   1) pEarn = maxD X maxD matrix of earn probability (1st dimension must
%              be time invested while 2nd dimension must be time remaining)
%outputs:
%   1) slopeInvested = maxD X nDegrees vector of coefficients from polyfit
%parameters:
%   1) nDpolyfit = degrees for polyfit (1 = linear)
%   2) minSlopeIDX = minumum number of ~NaN values allowed for line fit

nDpolyfit = 1;
minSlopeIDX = 1;
process_varargin(varargin);

maxD = size(pEarn,1);
x = 1:maxD;
slopeInvested = nan(maxD,nDpolyfit+1); %+1 for constant coefficient


for iD = 1:(maxD-1) %1 s invested through 29 s invested
    curLine = pEarn(iD,:);
    slopeIDX = ~isnan(curLine);
    
    if sum(slopeIDX) > minSlopeIDX
        slopeInvested(iD,:) = polyfit(x(slopeIDX),curLine(slopeIDX),nDpolyfit);
    end

end
