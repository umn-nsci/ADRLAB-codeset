function [PETH, X0] = tsdPETH0(X, t, w, varargin)

% [PETH,X0D] = tsdPETH0(X, t, w)
%
% input: 
%        TSD X
%        Event times t
%        Window w - specified in SAMPLES
% 
% output
%        TSD PETH with t = window, data = peth
%        X0 stack of aligned data
%
% This version does not resample data, but rather just returns the data
% samples around the window w. Thus, for example, tsdPETH0(X,t,-10:10)
% returns all of the cases of the 10 samples before and 10 samples after
% each event.  This **does NOT** check to make sure the tsd has a
% consistent sampling rate.  It is, however, very fast.
%
% created ADR 2023-12

dt = [];
process_varargin(varargin);

if isa(t, 'ts')
    t = t.time;
end
if isempty(dt)
    dt = X.dt;
end

X0 = nan(length(t), length(w));
W0 = w * dt;

for iT = 1:length(t)
    iX = binsearch(X.T, t(iT));
    if ~isempty(iX) && (iX + w(1) > 0) && (iX + w(end) < length(X.T))
        X0(iT,:) = X.D(iX + w);
    end
end

PETH = tsd(W0', nanmean(X0)');
