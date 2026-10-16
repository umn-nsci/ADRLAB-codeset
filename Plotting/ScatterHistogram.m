function h = ScatterHistogram(x,y,options)

% ScatterHistogram(x,y,options)
%
% INPUTS
%   x = n x 1 double
%   y = n x 1 double
%
% OPTIONS
%   x_bins = 64; x_min; x_max
%   y_bins = 64; y_min; y_max
%   colorscale (defaults to let MATLAB do what it wants)
%   dotsize = 10
%
% ADR 2025 October
% version 1.0

arguments
    x (:,1) {double}
    y (:,1) {double}

    options.x_bins = 64;
    options.x_min = min(x, [], 'omitnan');
    options.x_max = max(x, [], 'omitnan');
    options.y_bins = 64;
    options.y_min = min(y, [], 'omitnan');
    options.y_max = max(y, [], 'omitnan');

    options.normalize_x = false;
    options.normalize_y = false;

    options.colorscale = [];
    options.MarkerSize = [];
    options.colormap = 'jet';
end

assert(length(x)==length(y));

if isempty(options.MarkerSize)
    if length(x)>10000
        options.MarkerSize = 1;
    else
        options.MarkerSize = 10;
    end
end

k = ~isnan(x) & ~isnan(y);
x = x(k); y = y(k);

nP = length(x);

x_edges = [-inf linspace(options.x_min, options.x_max, options.x_bins) inf];
y_edges = [-inf linspace(options.y_min, options.y_max, options.y_bins) inf];

[H, ~, ~, bx, by] = histcounts2(x, y, x_edges, y_edges, "Normalization", "probability");

if options.normalize_y
    for iH = 1:size(H,1)
        H(iH,:) = H(iH,:)/sum(H(iH,:), 'omitnan');
    end
end

if options.normalize_x
    for iH = 1:size(H,2)
        H(:,iH) = H(:,iH)/sum(H(:,iH), 'omitnan');
    end
end

c = nan(nP,1);
for iP = 1:nP
    c(iP) = H(bx(iP), by(iP));
end

h = scatter(x, y, options.MarkerSize, c, "filled");

if ~isempty(options.colorscale), clim(options.colorscale); end
colormap(options.colormap);

