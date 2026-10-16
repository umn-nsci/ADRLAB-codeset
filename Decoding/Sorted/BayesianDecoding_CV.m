function [B, Q, TC, folds] = BayesianDecoding_CV(S, Xc, dt, varargin)
% Perform cross-validated Bayesian decoding using a uniform stimulus prior.
%
% USAGE
%   B = BayesianDecoding_CV(S, Xc, dt, 'OptArgName', OptArgValue)
%
%    OR
%
%   [B, Q, TC, folds] = BayesianDecoding_CV(___)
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
%   dt - decoding timebin duration (in seconds), or, a vector of time bin
%       edges for decoding.
%
% OPTIONAL INPUTS
%   Nfolds - number of cross-validation folds (default=10)
%   Window - time window duration in seconds around test period to exclude
%       from training data during cross-validation (default=1s)
%   TrainMask - mask of time to use for training data.  Should be a tsd
%       object with boolean data.
%
% OUTPUT
%   B - the decoded stimulus.  A structure with fields:
%           B.pxs - tsd of the decoding posterior over time (Ntimepoints-by-Nbins1-...)
%           B.min - min bin value in each stimulus dimension
%           B.max - max bin value in each stimulus dimension
%           B.nBin - number of bins in each stimulus dimension
%   Q - tsd of firing rates by time. Q.D is Ntimepoints-by-Ncells.
%   TC - cell array of tuning curves used for each fold.
%   folds - test fold for each decoding sample (size(B.pxs.D,1)-length vector)
%
% EXAMPLE
%   S = cell array of spike time ts objects
%   Xc = {{vt.x, 16}, {vt.y, 16}};
%   B = BayesianDecoding_CV(S, Xc, 0.05, 'Nfolds', 5, 'Window', 10);
%
% Jan 2018
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

% GWD Jul7 2020 Added an clause that bypasses cross validation procedures
% if Nfolds == 1

% Optional arguments
Nfolds = 10;
Window = 1;
tStart = min(cellfun(@starttime, S));
tEnd = max(cellfun(@endtime, S));
TrainMask = [];
process_varargin(varargin);

% Make first element of each Xc a cell if not already
for iX = 1:length(Xc)
    if ~iscell(Xc{iX})
        Xc{iX} = {Xc{iX}};
    end
end

% Mask training data
if ~isempty(TrainMask)
    toss = ~logical(interp1(TrainMask.T, double(TrainMask.D), ...
                            Xc{1}{1}.T, 'nearest', 'extrap'));
    for iX = 1:length(Xc)
        Xc{iX}{1}.D(toss, :) = nan;
    end
end

% Compute time bins for decoding
if isscalar(dt)
    bins = tStart:dt:tEnd;
else
    bins = dt;
end

% Generate Q matrix (spikes per bin for each cell)
[Q, dts] = MakeQfromS_NonUniformTime(S, ts(bins), ...
    'tStart', bins(1), ...
    'tEnd', bins(end));

% Cross-validate
T = Q.range(); %times at which to decode
Nt = length(T); %number of decoding bins

if Nfolds == 1 % No cross validation
    folds = ones(Nt, 1);
    
    % Generate tuning curve
    TC_train = TuningCurves(S, Xc);
    TC{1} = TC_train; %store tuning curves used
    
    % Decode
    tB = BayesianDecoding_NonUniformTime(Q, dts, TC_train);
    pxs = tB.pxs.D;
    
else
    T0 = Q.starttime(); %start time of decoding
    D = Q.endtime()-T0; %duration of decoding time
    Ntpf = floor(Nt/Nfolds); %number of timepoints per fold
    pxs = []; %to store the decoding
    folds = nan(Nt, 1); %to store test fold of each decoding sample
    TC = cell(Nfolds, 1); %to store tuning curves used for each fold
    for iF = 1:Nfolds
        
        % Get test period
        f0 = (iF-1)*Ntpf+1;
        f1 = f0+Ntpf-1;
        if iF==Nfolds; f1 = Nt; end %last fold goes to end
        
        % Extract test data
        tinds = f0:f1; %test indexes
        Q_test = tsd(T(tinds), Q.D(tinds,:));
        dts_test = dts(tinds); %time dur of each bin in Q_test
        folds(tinds) = iF; %store fold data
        
        % Mask spikes during test period
        test0 = T(f0)-Window; %beginning of mask for test period
        test1 = T(f1)+Window; %end of mask for test period
        tS = cell(length(S), 1); %spiking from this training period
        for iS = 1:length(S) %mask spikes during test period
            tss = S{iS}.T;
            tS{iS} = ts(tss(tss<test0 | tss>test1));
        end
        
        % Mask tracking during test period
        tXc = Xc;
        for iX = 1:length(Xc)
            tXc{iX}{1} = tXc{iX}{1}.mask(test0, test1);
        end
        
        % Generate tuning curves from training period
        TC_train = TuningCurves(tS, tXc);
        TC{iF} = TC_train; %store tuning curves used for each fold
        
        % Decode this fold
        tB = BayesianDecoding_NonUniformTime(Q_test, dts_test, TC_train);
        pxs = [pxs; tB.pxs.D];
        
    end
end

% Return decoding struct
B.pxs = tsd(T, pxs);
B.min = tB.min;
B.max = tB.max;
B.nBin = tB.nBin;

end
