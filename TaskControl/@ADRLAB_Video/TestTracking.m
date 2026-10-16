function OK = TestTracking(V, varargin)

cycleTime = 5; % seconds
imageTitle = 'Test Tracking';
process_varargin(varargin);

readyToGo = false;

while ~readyToGo
	hFigure = V.ShowRat(V.GetFrame);
	title(imageTitle);
	tIMt = clock;
	while etime(clock,tIMt) < cycleTime
		[t,x,y,IM] = V.TrackRat;
		V.ShowRat(IM, x, y);
	end
	
	OK = questdlg('Tracking OK?');
	switch(OK)
		case 'Yes', readyToGo = true;
		case 'No', readyToGo = false;
		case 'Cancel'
			delete(V);
			return;
	end
	close(hFigure);
end

end

