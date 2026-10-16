function [Q,dt] = MakeQfromS_timebins(S, t0, t1)

% [Q,dt] = MakeQfromS_timebins(S, t0, t1)
%
% INPUTS:
%    S = set of spike trains (typically sd.S)
%    t0 = list of start times of each bin
%    t1 = list of end times of each bin
%
%    uses histcounts: for each cell, identifies which bin it falls into
%    using [t0 inf] as an edge, and which bin it falls into using [-inf t1]
%    as an edge. If bin assignments are equal then keep it and rehistcount
%    to that bin.
%  
%    returns Q and dt as tsds
%
% ADR 2024-02-06

assert(length(t0) == length(t1));
nT = length(t0);
nC = length(S);

% restrict
S = cellfun(@(x) restrict(x,t0(1),t1(end)), S, 'UniformOutput', false);
    
% build Q
Q0 = nan(nT,nC);
for iC = 1:nC
    [~,~,b0] = histcounts(S{iC}.time, [t0; inf]);
    [~,~,b1] = histcounts(S{iC}.time, [-inf; t1]);
    k = b0==b1;
    
    H = histcounts(b0(k),-0.5+(1:(nT+1)));
    Q0(:,iC) = H';
end

% clean up
Q = tsd(t0, Q0);
dt = t1-t0;