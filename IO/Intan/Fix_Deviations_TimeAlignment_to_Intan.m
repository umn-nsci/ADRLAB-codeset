function [T] = Fix_Deviations_TimeAlignment_to_Intan(T, options)

% T = Fix_Deviations_TimeAlignment_to_Intan(T, options)
% INPUTS
%   T - time from time_alignment file
% OUTPUTS
%   T - time with deviations realigned

arguments
    T    
    options.fix_deviations = 10;  % how far outside the median to fix
end

if options.fix_deviations > 0
    dT = diff(T);
    k = find(abs(dT) > options.fix_deviations * abs(median(dT)));
    k = unique(cat(2,k,k+1));
    T(k) = nan;
    T = fillmissing(T, 'linear');
end

end