function [B] = BayesianDecoding_Recursive(PSX, Xc, R, varargin)
% Perform recursive Bayesian decoding using a stimulus prior which 
% corresponds to a certain speed-up or "timescale" relative to realtime.
% given p(S|x) from an ensemble of cells.
%
% USAGE
%   B = BayesianDecoding_Recursive(PSX, Xc, R, 'OptArgName', OptArgValue)
%
% INPUT
%   PSX - tsd with p(S|x) according to a non-recursive decoding model
%       .D should be Ntimepoints-by-Nstim1bins-by-Nstim2bins-...
%   Xc - Stimulus values and bin definitions. N-stimulus-dimensions length
%       cell array, each of which can be:
%         Xc{i} can be {V, min, max, nbin}
%         Xc{i} can be {V, nbin}
%         Xc{i} can be {V}
%         Xc{i} can be V
%            where
%              min = minimum along that dimension 
%                 (defaults to minimum value on that dimension)
%              max = maximum along that dimension
%                 (defaults to maximum value on that dimension)
%              nBins = number of bins along that dimension (defaults to 64)
%              V is a tsd along which we are finding the tuning curve
%   R - transition matrix for the desired timescale (Nbins-by-Nbins)
%
% OPTIONAL INPUT
%   i0 - start index for decoding (default is to do all indexes).  Or, 
%        set i0 to be a vector and i1 to empty (or nothing) to run on 
%        specific indexes.
%   i1 - end index for decoding
%   epsilon - a tiny but nonzero value (default=1e-100)
%
% OUTPUT
%   B - the decoding of the model with the given timescale.  A structure
%         with fields:
%           B.pxs - tsd of the decoding over time (same timepoints as PSX)
%           B.min - min bin value in each stimulus dimension
%           B.max - max bin value in each stimulus dimension
%           B.nBin - number of bins in each stimulus dimension
%
% EXAMPLE
%   S = cell array of spike time ts objects
%   dims = {{vt.x, 16}, {vt.y, 16}};
%   Q = MakeQfromS(S, 0.05);
%   TC = TuningCurves(S, dims);
%   B = BayesianDecoding(Q, TC); %non-recursive bayesian decoding
%   R = TransitionMatrix(B.pxs.T, dims); %transition matrix
%   R_1x = Timescale(R, 1); %1x transition matrix
%   B1x = BayesianDecoding_Recursive(B.pxs, dims, R_1x); %RBD 1x timescale
%   R_4x = Timescale(R, 4); %4x transition matrix
%   B4x = BayesianDecoding_Recursive(B.pxs, dims, R_4x); %RBD 4x timescale
%
% Sep 2017
%   Updated May 2018 w/ i0, i1, and LastPost to allow for cross validation
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

% Optional arguments
i0 = [];
i1 = [];
LastPost = [];
epsilon = 1e-100; % a tiny but non-zero value
process_varargin(varargin);

% Flatten p(S|x)
dims = size(PSX.data());
Nt = dims(1); %number of timesteps
Nb = prod(dims(2:end)); %number of bins
psx = reshape(PSX.data(), [Nt Nb]);
psx(isnan(psx)) = 0; %can't have nans when doing the mat mul

% Check PSX matches bin definitions
assert(size(R,1)==Nb, ...
    'Dimension mismatch: different number of bins in PSX and Xc.');

% Allocate array for posterior
pxs = nan(size(psx));

% Get indexes to run on
if isvector(i0) && isempty(i1)
    inds = i0;
elseif isscalar(i0) && isscalar(i1)
    inds = i0:i1; %#ok
else
    inds = 1:size(psx,1);
end

% Assume uniform prior for 1st timestep
if ~isempty(inds) && inds(1)==1
    pxs(inds(1),:) = psx(inds(1),:); %assume uniform prior for 1st timestep
    pxs(inds(1),:) = pxs(inds(1),:)/nansum(pxs(inds(1),:)); %normalize
    indsT = inds(2:end);
else % incorporate previous timestep's posterior
    pxs(inds(1)-1,:) = LastPost(:);
    pxs(inds(1)-1,:) = pxs(inds(1)-1,:)/nansum(pxs(inds(1)-1,:));
    indsT = inds;
end

% Do the decoding!
for iT = indsT
    pxs(iT,:) = psx(iT,:).*(pxs(iT-1,:)*R);  %recursive bayesian decoding
    pxs(iT,:) = pxs(iT,:) + epsilon;         %add epsilon
    pxs(iT,:) = pxs(iT,:)/nansum(pxs(iT,:)); %normalize
end

% Output as a structure
if isempty(i0) && isempty(i1)
    B.pxs = tsd(PSX.range(), reshape(pxs, [Nt dims(2:end)]));
else
    B.pxs = tsd(PSX.T(inds), reshape(pxs(inds,:), ...
                                     [length(inds) dims(2:end)]));
end

% Get bin info from bin definitions
[B.min, B.max, B.nBin, ~] = GetBinInfo(Xc);

end
