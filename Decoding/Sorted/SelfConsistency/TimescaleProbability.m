function [PT] = TimescaleProbability(S, Xc, dt, timescales, varargin)
% Compute the probability of each of a set of timescale models given tuning
% curves and firing rates, using cross-validated Bayesian decoding and 
% cross-validated computation of the transition matrixes.
%
% USAGE
%   PT = TimescaleProbability(S, Xc, dt, timescales)
%
% INPUT
%   S - cell array (length number of cells) of ts objects with spike times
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
%   dt - decoding timebin duration (in seconds)
%   timescales - vector of timescales at which to compute self-consistency
%
% OPTIONAL INPUTS
%   Nfolds - number of cross-validation folds (default=10)
%   Window - time window duration in seconds around test period to exclude
%       from training data during cross-validation (default=1s)
%
% OUTPUT
%   PT - probability of each timescale model (relative to the other
%        timescale models!) for each time bin (Ntimepoints-by-Ntimescales)
%
% EXAMPLE
%   S = cell array of spike time ts objects
%   Xc = {{vt.x, 16}, {vt.y, 16}};
%   dt = 0.01;
%   timescales = [1 4 8 16 32 64 99];
%   PT = TimescaleProbability(S, Xc, dt, timescales);
%   [~, best] = max(SC, [], 2);
%   % now the best timescale @ each timepoint is timescales(best)
%
% May 2018
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

% Optional arguments
Nfolds = 10;
Window = 1;
process_varargin(varargin);

% Compute self-consistency
SC = SelfConsistency_MultipleTimescales_CV(S, Xc, dt, timescales, ...
        'Nfolds', Nfolds, 'Window', Window);

% Convert to p(timescale)
SC_D = SC.D-max(SC.D, [], 2);
PT = exp(SC_D);
PT = PT./sum(PT,2);

% Make a tsd
PT = tsd(SC.range, PT);

end

