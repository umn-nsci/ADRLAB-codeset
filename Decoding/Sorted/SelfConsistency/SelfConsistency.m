function [SC] = SelfConsistency(B, Q, TC)
% Compute the log self-consistency between the activity of an ensemble of 
% cells and the decoding of that activity using some model.
%
% USAGE
%   SC = SelfConsistency(B, Q, TC, Xc);
%
% INPUT
%   B - the decoding of the model with the given timescale.  A structure
%         with fields:
%           B.pxs - tsd with p(x|S) according to some decoding model
%               .D should be Ntimepoints-by-Nstim1bins-by-Nstim2bins-...
%           B.min - min bin value in each stimulus dimension
%           B.max - max bin value in each stimulus dimension
%           B.nBin - number of bins in each stimulus dimension
%   Q - tsd or ctsd of firing rates by time - see MakeQfromS.m
%   TC - the tuning curves, see TuningCurves.m
%
% OUTPUT
%   SC - the log self-consistency (Ntimepoints-length vector)
%
% NOTE:
%   This function computes the *log* of the self consistency, not the raw
%   self-consistency metric (which would be between 0 and 1).
%
% Nov 2017
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

% Handle both tsd and ctsd for Q
if isa(Q, 'tsd')
    dt = nanmean(diff(Q.T));
elseif isa(Q, 'ctsd')
    dt = Q.dT;
else
    error('Q must be either a tsd or a ctsd object')
end

% Convert structures to arrays of correct size
TCsize = size(TC.H);
Nc = TCsize(1); %number of cells
Nb = prod(TCsize(2:end)); %number of bins
S = full(Q.D); %convert from a sparse matrix!
L = dt * reshape(TC.H, Nc, Nb)' ./ ... expected number of spikes
    repmat(reshape(TC.Occ, 1, Nb), Nc, 1)'; %per X-bin per timebin
L(isnan(L)) = 0; %no NaNs!
PXS = reshape(B.pxs.D, size(B.pxs.D,1), Nb)';

% Compile SelfConsistency_mex if not already compiled
if isempty(which('SelfConsistency_mex'))
    curDir = pwd;
    [mexPath, ~, ~] = fileparts(which('SelfConsistency_mex.c'));
    cd(mexPath);
    mex('SelfConsistency_mex.c');
    cd(curDir);
end

% Compute self consistency (using a mex func cuz it's slow in Matlab)
SC = SelfConsistency_mex(S, L, PXS);

end
