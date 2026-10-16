function [SC] = SelfConsistency_MultipleTimescales_CV(S, Xc, dt, timescales, varargin)
% Compute the self-consistency over multiple timescales given tuning curves
% and firing rates, using cross-validated Bayesian decoding and computation 
% of the transition matrixes.
%
% USAGE
%   SC = SelfConsistency_MultipleTimescales_CV(S, Xc, dt, timescales)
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
%   SC - the log self-consistency for each timescale
%       (Ntimepoints-by-Ntimescales)
%
% EXAMPLE
%   S = cell array of spike time ts objects
%   Xc = {{vt.x, 16}, {vt.y, 16}};
%   dt = 0.01;
%   timescales = [1 4 8 16 32 64 99];
%   SC = SelfConsistency_MultipleTimescales_CV(S, Xc, dt, timescales);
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

% Compute the likelihood (non-recursive Bayesian decoding)
[B, Q, TC, folds] = BayesianDecoding_CV(S, Xc, dt, ...
                'Nfolds', Nfolds, 'Window', Window);
QT = Q.range();

% Dimensions
Nt = length(B.pxs.T); %number of timepoints
Nts = length(timescales); %number of timescales

% Compute recursive Bayesian decoding for each fold
LastPost = cell(Nts,1); %store posterior at last timestep of previous fold
uFolds = unique(folds); %list of fold IDs
SC = zeros(Nt, Nts); %self consistency over time for each timescale
for iF = 1:length(uFolds) %for each fold,
    
    % Get start and end index of this fold
    test = folds==uFolds(iF); %indexes for this fold
    train = ~test;
    i0 = find(test, 1); %start index of fold
    i1 = find(test, 1, 'last'); %end index of fold
    
    % Compute transition matrix, tuning curves, and Q matrix for this fold
    R = TransitionMatrix(B.pxs.T(train), Xc); %transition matrix 1X
    tQ = tsd(QT(test), Q.D(test,:)); %Q matrix for this fold
    tTC = TC{uFolds(iF)}; %tuning curves for this fold
    
    % Compute self consistency for each timescale for this fold
    for iT = 1:Nts %for each timescale,
        tR = Timescale(R, timescales(iT)); %transition matrix
        tB = BayesianDecoding_Recursive(B.pxs, Xc, tR, ... recursive
                'i0', i0, 'i1', i1, ...                    Bayesian
                'LastPost', LastPost{iT});                %decoding
        SC(test,iT) = SelfConsistency(tB, tQ, tTC); %self consistency
        LastPost{iT} = tB.pxs.D(end,:); %store posterior @ last timestep
    end
end

% Make tsd
SC = tsd(B.pxs.T, SC);

end

