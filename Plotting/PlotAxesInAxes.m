function PlotAxesInAxes(ax, plottingFunction, xloc, yloc, xscale, yscale, xRange, yRange, xdata, ydata, varargin)

x0 = xdata - min(xRange); % set to 0;
x0 = xscale * x0; %s scale
x0 = x0 - xscale*(max(xRange(:))-min(xRange(:)))/2;
x0 = x0 + xloc; % locate @center;

y0 = ydata - min(yRange); % set to 0;
y0 = yscale * y0; %s scale
y0 = y0 - yscale*(max(yRange(:))-min(yRange(:)))/2;
y0 = y0 + yloc; % locate @center;

H = ishold;
axes(ax);
hold on;
feval(plottingFunction, x0, y0, varargin{:});
if H, hold on; else hold off; end


%  pcolor2 = @(a,b,c) evalc('pcolor(a,b,c); shading flat;')