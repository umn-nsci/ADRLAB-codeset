% Novel Object Location Habituation RunTask

function RunTask(self)

% SAMPLING
fprintf('Hit any key to start sampling session.\n');
pause

self.sessionIn = 0;
self.maxTime = self.sessionTimes(1);
self.RunTask@ADRLAB_Task;
sound(self.EOTaskSound.y, self.EOTaskSound.Fs);

end