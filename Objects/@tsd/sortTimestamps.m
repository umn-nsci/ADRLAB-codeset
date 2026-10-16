function tso = sortTimestamps(tsin)

% tso = keep(tsin, OK)
% sorts timestamps
%
% ADR v6.0 2011/12

if all(tsin.T(2:end) > tsin.T(1:(end-1)))
    tso = tsin;
    return
end

disp('Warning: Sorting Timestamps is not recommended.');

T = tsin.range();
[T, order] = sort(T);
D = tsin.data();

dim = size(D);
D = reshape(D, length(T), prod(dim(2:end)));
D = D(order, :);
D = reshape(D, dim);

tso = tsd(T, D);