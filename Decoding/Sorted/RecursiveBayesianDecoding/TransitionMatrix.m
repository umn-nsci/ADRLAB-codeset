function [R] = TransitionMatrix(T, Xc)
% Compute the realtime (1X) transition matrix given stimulus bin 
% definitions and stimulus samples.
%
% INPUT
%   T - Time points at which to sample stimulus (vector or ts object)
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
%
% OUTPUT
%   R - The transition matrix (Nbins-by-Nbins)
%       R(F,T) is the number of transitions from bin F to bin T.
%
% Nov 2017
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

% Convert time to correct format
if isa(T, 'ts')
    T = T.range();
end

% Get bin IDs of resampling tracking
[Xb, Nb] = StimulusToBinNumber(T, Xc);
Xb = Xb(~isnan(Xb)); %toss nans

% Compute transition matrix
R = zeros(Nb); %the transition matrix
for iT = 2:length(Xb) 
    R(Xb(iT-1),Xb(iT)) = R(Xb(iT-1),Xb(iT)) + 1; %count transitions
end

end 
