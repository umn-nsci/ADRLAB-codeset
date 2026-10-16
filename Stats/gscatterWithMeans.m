function [h,e] = gscatterWithMeans(x,y,g)

k = ~isnan(x) & ~isnan(y) & ~isundefined(g);
x = x(k); y = y(k); g = g(k);

h = gscatter(x,y,g);
L = legend;
L.AutoUpdate = 'off';

mx = grpstats(x,g,'mean'); sx = grpstats(x,g,'sem');
my = grpstats(y,g,'mean'); sy = grpstats(y,g,'sem');
hold on
for iH = 1:length(h)
    e(iH) = errorbar(mx(iH),my(iH),sy(iH),sy(iH),sx(iH),sx(iH));
    e(iH).Color = 0.55 * h(iH).Color;
    e(iH).MarkerSize = 2 * h(iH).MarkerSize;
    e(iH).LineWidth = 2;
end
    