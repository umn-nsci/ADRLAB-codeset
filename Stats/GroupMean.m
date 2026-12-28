function [mu, C, se, sd] = GroupMean(y, x, options)

% [mu, C, se, sd] = GroupMean(x, y, varargs)
%
% C = binCenters
% mu = mean at each bin
% se = stderr at each bin
%
% varargins:
%   nBins = 10;
%   xrange = [min(x) max(x)];
%   E = linspace(xmin, xmax, nBins);

% ADR 2022-01-04 now works with nans.

arguments
    y (1,:) double;
    x (1,:) double;

    options.nBins = 10;
    options.xrange = [nanmin(x(:)) nanmax(x(:))];
end

E = linspace(options.xrange(1), options.xrange(2), options.nBins+1);
k = ~isnan(x) & ~isnan(y);
x=x(k); y = y(k);
x=x(:); y = y(:);
assert(all(size(x)==size(y)));

x0 = discretize(x, E);
mu = accumarray(x0, y, [length(E)-1 1], @nanmean, nan);
se = accumarray(x0, y, [length(E)-1 1], @nanstderr, nan);
sd = accumarray(x0, y, [length(E)-1 1], @nanstd, nan);
C = (E(1:(end-1)) + E(2:end))/2;
C = C';
