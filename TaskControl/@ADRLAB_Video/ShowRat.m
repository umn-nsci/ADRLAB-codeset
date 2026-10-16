function hFigure = ShowRat(IM, x, y)

persistent hPlot

if isempty(hPlot) || ~isvalid(hPlot) || ~isvalid(get(hPlot, 'parent')) || nargin==1 % first time or window closed
	hFigure = figure;
	imagesc(IM);
	colormap(gray);
	hold on
	hPlot = plot(nan,nan, 'r*');	
	axis off
else
	hFigure = get(hPlot, 'parent');
	set(hPlot, 'XData', x, 'YData', y);
end