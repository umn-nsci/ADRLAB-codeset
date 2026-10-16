function [SC] = SelfConsistency_MultipleTimescales(Q, TC, Xc, timescales)
% Compute the self-consistency over multiple timescales given tuning curves
% and firing rates.
%
% USAGE
%   SC = SelfConsistency(B, Q, TC, Xc);
%
% INPUT
%   Q - tsd of firing rates by time - see MakeQfromS.m
%   TC - the tuning curves, see TuningCurves.m
%   Xc - Stimulus values and bin definitions. N-stimulus-dims length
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
%   timescales - vector of timescales at which to compute self-consistency
%
% OUTPUT
%   SC - the log self-consistency for each timescale
%       (Ntimepoints-by-Ntimescales)
%
% EXAMPLE
%   S = cell array of spike time ts objects
%   Xc = {{vt.x, 16}, {vt.y, 16}};
%   Q = MakeQfromS(S, 0.05);
%   TC = TuningCurves(S, Xc);
%   timescales = [1 4 8 16 32 64 99];
%   SC = SelfConsistency_MultipleTimescales(Q, TC, Xc, timescales)
%   [~, best] = max(SC, [], 2);
%   % now the best timescale @ each timepoint is timescales(best)
%
% Nov 2017
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

B = BayesianDecoding(Q, TC); %non-recursive bayesian decoding
R = TransitionMatrix(B.pxs.T, Xc); %transition matrix 1X
Nt = length(B.pxs.T); %number of timepoints
Nts = length(timescales); %number of timescales
SC = zeros(Nt, Nts); %self consistency over time for each timescale
for iT = 1:Nts %for each timescale,
    fprintf('Timescale %d\n', timescales(iT));
    tR = Timescale(R, timescales(iT)); %transition matrix for this timescale
    tB = BayesianDecoding_Recursive(B.pxs, Xc, tR); %recursive bayesian decoding w/ this timescale
    SC(:,iT) = SelfConsistency(tB, Q, TC); %self consistency at this timescale
end

SC = tsd(tB.pxs.T, SC);
end