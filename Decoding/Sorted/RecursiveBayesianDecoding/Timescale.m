function [To] = Timescale(Ti, timescale, varargin)
% Find the transition matrix corresponding to a certain speed-up or
% "timescale" relative to realtime, given relitime (1X) transition matrix.
%
% USAGE
%   To = Timescale(Ti, timescale, 'symmetric', true)
%
% INPUT
%   Ti - The transition matrix (Nbins-by-Nbins)
%           should just be non-normalized counts of transitions, where
%           Ti(F,T) is the number of transitions from bin F to bin T.
%   timescale - the desired timescale.  How many times faster than
%       realtime.  Must be an integer.
%
% OPTIONAL INPUT
%   symmetric - whether or not to make the transition matrix symmetric
%       that is, make forward and backward movement equally likely.
%
% OUTPUT
%   To - The timescale-X transition matrix (Nbins-by-Nbins)
%       To(F,T) is the probability of transitioning from bin F to bin T.
%
% Nov 2017
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

% Process and check inputs
symmetric = false;
epsilon = 1e-100; % a tiny but non-zero value
process_varargin(varargin);
assert(size(Ti,1)==size(Ti,2), 'Input transition matrix must be square.');
assert(floor(timescale)==timescale, 'Timescale must be an integer.');

% Symmetric transition matrix?
if symmetric
    Ti = (Ti + Ti')/2;
end

% Want uniform transition matrix?
if timescale==0
    To = ones(size(Ti));
    To = To./nansum(To);
    return;
end

% Backwards timescale?
if timescale<0
    Ti = Ti'; %transpose of forward mat. is same as building it backwards
    timescale = -timescale; %and now act as if forward timescale
end

% Normalize such that each column sums to 1
Ti = Ti + epsilon;
Ti = Ti./nansum(Ti);

% Project transition matrix forward in time according to timescale
To = Ti^timescale;

% Normalize such that each column sums to 1
To = To + epsilon;
To = To./nansum(To);

end 
