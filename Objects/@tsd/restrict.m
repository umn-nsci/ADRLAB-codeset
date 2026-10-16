function tso = restrict(tsa, t0, t1, options)

% 	tso = Restrict(tsa, t0, t1)
% 	Returns a new tsd so that Data is between 
%		timestamps t0 and t1, where t0 and t1 are in units
%
%   If units are not specified, assumes t has same units as D
%   t0 and t1 can be arrays
%
% ADR 2011
% version L6.0

% ADR 2025 added keepflag (true = keep; false = don't keep, default=keep)
% changed to use arguments block

arguments
    tsa (1,1) tsd;
    t0 (:,1) double;
    t1 (:,1) double;

    options.keepflag = true;    
end
tsa_size = size(tsa.D);

[~, index_restricted] = tsa.restrict@ts(t0,t1, keepflag=options.keepflag);

T = tsa.T(index_restricted);
D = tsa.D(index_restricted,:);
D = reshape(D, [length(T), tsa_size(2:end)]);
tso = tsd(T,D);
