function [tso, ixo] = restrict(tsa, t0, t1, options)

% 	[tso,ixo] = Restrict(tsa, t0, t1)
% 	Returns a new tsa (ts) R so that only D.Data is between 
%		timestamps t0 and t1, where t0 and t1 are in units
%
%   If units are not specified, assumes t has same units as D
%   t0 and t1 can be arrays
%
% ADR 2011
% version L6.0
%
% ADR 2025 added keepflag (true = keep; false = don't keep, default=keep)
% changed to use arguments block
% ADR 2025 added returns ixo = indices kept (for tsd)

arguments
    tsa (1,1) ts;
    t0 (:,1) double;
    t1 (:,1) double;

    options.keepflag = true;
end

assert(length(t0) == length(t1),'t0 and t1 must be same length');

keep = false(size(tsa.T));

for iT = 1:length(t0)
	keep = keep | (tsa.T >= t0(iT) & tsa.T <= t1(iT));	
end

if options.keepflag==false
    keep = ~keep;
end
    
ixo = keep;
tso = ts(tsa.T(keep));

