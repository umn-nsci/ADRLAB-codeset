function test_ploterr
% Tests the ploterr function
%
% May 2018
% Brendan Hasz
% haszx010@umn.edu

% Plot a line with error:
figure
x = linspace(0, 1, 10);
y = 2*x+0.2*randn(size(x));
e = 0.3+0.3*rand(size(x));
ploterr(x, y, e)

% Plot a line with separate positive and negative error:
figure
Epos = 0.3+0.3*rand(size(x));
Eneg = 0.6+0.3*rand(size(x));
ploterr(x, y, Epos, Eneg)

% Plot grouped data mean and SEM:
figure
x = ceil(3*rand(20,1)); %grouping variable
y = randn(size(x));
y(x==1) = y(x==1) + 1;
y(x==2) = y(x==2) - 1;
ploterr(x, y, 'Group', true, 'Labels', {'A', 'B', 'C'})

% Plot continuous-time data mean and SEM:
figure
Nt = 10; %number of timepoints
Ns = 5;  %number of samples/trials
x = linspace(0, 1, Nt); %timepoints
y = 2*repmat(x, Ns, 1)+0.5*randn(Ns,Nt); %Nsamples-by-Ntimepoints
ploterr(x, y)

% Show individual points
figure
ploterr(x, y, 'ShowPoints', true)

% Plot standard deviation instead of SEM
figure
ploterr(x, y, 'Error', 'std')

% Plot median and 68% interval (1 sigma of true distribution)
figure
ploterr(x, y, 'Error', 'prc')

% Plot median and 95% interval
figure
ploterr(x, y, 'Error', 'prc', 'PercTile', 95)

% Adjust transparency of shaded area, line width, colors, and linespec
figure
ploterr(x, y, ...
  'Color', 'orange', 'LineWidth', 5, 'LineSpec', '--', ...
  'Alpha', 0.5, 'ShowPoints', true, 'PointColor', 'pink', ...
  'MarkerSize', 20)

% Plot two lines with a legend.
figure
h1 = ploterr(x, y);
h2 = ploterr(x, -y, 'Color', 'orange');
legend([h1 h2], {'Line 1', 'Line 2'})

% Plot several lines, auto-generating new colors for each:
figure
x = linspace(0, 1, 10);
for iL = 1:5
  y = iL+randn(length(x));
  ploterr(x, y, 'Color', iL)
end

close all

end
