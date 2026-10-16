function KNN_Decoding_2D_pts(G, x, y, dt, options)
arguments
    G % Clusterless_KNN
    x % tsd
    y % tsd
    dt % either double or {t0,t1}    

    options.x_min = nanmin(x.data);
    options.x_max = nanmax(x.data);
    options.y_min = nanmin(y.data);
    options.y_max = nanmax(y.data);
end
assert(isa(G, 'Clusterless_KNN'));
assert(isa(x,'tsd'));
assert(isa(y,'tsd'));
assert(all(x.time==y.time));

if iscell(dt)
    % dt = {t0, t1}
    assert(numel(dt)==2);
    t0 = dt{1}; t1 = dt{2};
else
    % dt = double
    assert(isscalar(dt));
    assert(isfinite(dt));
    t0 = G.T(1):dt:G.T(end);
    t1 = t0+dt;
end

assert(numel(t0)==numel(t1));
assert(all(t1 > t0));

k = t0 >= G.T(1) & t1 <= G.T(end);
t0 = t0(k); t1 = t1(k);

nT = numel(t0);

clf;
axis([options.x_min options.x_max, options.y_min options.y_max]); hold on;
hXY = plot(x.data(t0(1)),y.data(t0(1)), 'mo', 'MarkerSize', 10, 'MarkerFaceColor', 'k');
hKNN = plot(nan,nan,'k.');

for iT = 1:nT
    ixG = G.T >= t0(iT) & G.T < t1(iT);
    if any(ixG)
        t_knn = G.T0(G.knn(ixG,:));
        x_nn = x.data(t_knn(:));
        y_nn = y.data(t_knn(:));
        set(hKNN, 'XData', x_nn, 'YData', y_nn);
    else
        set(hKNN, 'XData', nan, 'YData', nan);
    end
    set(hXY, 'XData', x.data(t0(iT)), 'YData', y.data(t0(iT)));

    title(num2str(t0(iT), '%.2f'))
    drawnow;
end

end