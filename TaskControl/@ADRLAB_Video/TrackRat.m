function [t,x,y,IM] = TrackRat(V)
% Track the rat on the track by subtracting current image from base image
% returns nan if can't see

% persistent xytBackup
% if isempty(xytBackup)
% 	xytBackup = nan(3,1);
% end

t = nan; x = nan; y = nan;
assert(~isempty(V.camera));

% Get time, frame#, and current frame
t = toc(V.videoParms.startTime);
IM = V.GetFrame();

IMg = IM;

% Subtract base frame
if ~isempty(V.baseFrame)
	if V.videoParms.useLED
		IMg = IMg - V.baseFrame;
	else
		IMg = V.baseFrame - IMg;
	end
end

% Threshold
IMbw = IMg>V.videoParms.level*255; %find pixels above thresh
if ~isempty(V.videoParms.mask) %apply mask
	IMbw(~V.videoParms.mask) = 0;
end

% Find x,y
X0 = V.videoParms.X(IMbw);
Y0 = V.videoParms.Y(IMbw);
x = median(Y0(:));
y = median(X0(:));

% Use area thresh if no LED
if ~V.videoParms.useLED
	if sum(IMbw(:))/(size(IMbw,1)*size(IMbw,2)) < V.videoParms.areathresh %too small a track
		x = nan;
		y = nan;
	end
end

% Backups
% if isnan(t); t=xytBackup(1); end % if GetFPTxyt couldn't figure out
% if isnan(x); x=xytBackup(2); end % x,y location, then just use the last
% if isnan(y); y=xytBackup(3); end % known position of the animal
% xytBackup = [t, x, y]; %save em
% 
end
