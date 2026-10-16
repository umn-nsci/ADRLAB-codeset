% Task control inititalize video
% base class
%
% ADR 2025-07-14 changed clock to tic/toc to handle the timing.
function RunTask(self)

self.totalPellets = 0;
self.totalLaps = 0;
self.startTime = tic;
self.curZone = 0;

self.t = self.video.TrackRat;
self.WriteMsg('Session start');
self.SessionStart;

if ~isempty(self.arduinoObject.intanTimer)
    start(self.arduinoObject.intanTimer);
end

while (toc(self.startTime) <= self.maxTime) ...
        && (self.totalPellets <= self.maxPellets)  ...
        && (self.totalLaps <= self.maxLaps)

    % Get Animal Position
    [self.t,x,y,IM] = self.video.TrackRat;

    % Write to tracking file
    self.video.WriteToTrackingFile(x, y, self.t);
    self.video.WriteToVideoFile(IM);
    self.video.ShowRat(IM, x, y);
    title(sprintf('%d,%d',x,y));

    % process internal
    self.pastZone = self.curZone;
    self.curZone = self.inZone(x,y);
    if isnan(self.curZone)
        self.curZone = self.pastZone;
    end

    if self.FLAG_curZoneZeroReset && self.curZone==0
        self.curZone = self.pastZone;
    end

    self.ProcessZone;

    if self.curZone ~= self.pastZone
        self.ExitZone(self.pastZone);
        self.EnterZone(self.curZone);
    end

    % report status
    self.UpdateStatusDisplay;
end
self.WriteMsg('Session complete');
self.SessionClose;

if ~isempty(self.arduinoObject.intanTimer)
    stop(self.arduinoObject.intanTimer);
end

end