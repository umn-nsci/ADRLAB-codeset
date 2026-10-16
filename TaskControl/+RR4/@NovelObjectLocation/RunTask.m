% Novel Object Location RunTask
% Determines which session one is in

function RunTask(self)

% SET UP
% mark three locations
fprintf('Mark location 1...');
TestTracking(self.video, 'imageTitle', 'Mark location 1');
[self.t, x, y] = self.video.TrackRat;
fprintf('%3.0f %3.0f\n', x, y);
self.WriteMsg(sprintf('Object-Location-1 %3.0f %3.0f', x, y));

fprintf('Mark location 2...');
TestTracking(self.video, 'imageTitle', 'Mark location 2');
[self.t, x, y] = self.video.TrackRat;
fprintf('%3.0f %3.0f\n', x, y);
self.WriteMsg(sprintf('Object-Location-2 %3.0f %3.0f', x, y));

fprintf('Mark location 3...');
TestTracking(self.video, 'imageTitle', 'Mark location 3');
[self.t, x, y] = self.video.TrackRat;
fprintf('%3.0f %3.0f\n', x, y);
self.WriteMsg(sprintf('Object-Location-3 %3.0f %3.0f', x, y));

% SAMPLING
fprintf('Hit any key to start sampling session.\n');
pause

self.sessionIn = 1;
self.maxTime = self.sessionTimes(1);
self.RunTask@ADRLAB_Task;
sound(self.EOTaskSound.y, self.EOTaskSound.Fs);

% Delay
fprintf('Hit any key to start delay session.\n');
pause

self.sessionIn = 2;
self.maxTime = self.sessionTimes(2);
self.RunTask@ADRLAB_Task;
sound(self.EOTaskSound.y, self.EOTaskSound.Fs);

% Test
fprintf('Hit any key to start Test session.\n');
pause

self.sessionIn = 3;
self.maxTime = self.sessionTimes(3);
self.RunTask@ADRLAB_Task;
sound(self.EOTaskSound.y, self.EOTaskSound.Fs);

end