function h = plotgm(x,y, options)

% plotgm(x,y,opts)
% plot with group mean

arguments
    x (:,1) double
    y (:,1) double

    options.limit (:,1) logical = true(size(x));
    options.plot_color = [0.5 0.5 0.5 0.5];
    options.errorbar_color = 'r';
        
    options.nBins = 10;
    options.xlabel = [];
    options.ylabel = [];
    options.title = [];

    options.scatter_histogram_flags = {};
end

assert(length(x)==length(y));
assert(length(x)==length(options.limit));
x = x(options.limit);
y = y(options.limit);

[mu,gx,se] = GroupMean(y,x,'nBins', options.nBins);

hold_status = ishold();
%h = plot(x, y, '.', 'color', options.plot_color); 
h(1) = ScatterHistogram(x, y, 'x_bins', options.nBins, 'normalize_y', true, options.scatter_histogram_flags{:});
hold on
h(2) = errorbar(gx, mu, se, 'color', options.errorbar_color, 'LineWidth', 2);
hold(hold_status);

xlabel(options.xlabel);
ylabel(options.ylabel);
title(options.title);