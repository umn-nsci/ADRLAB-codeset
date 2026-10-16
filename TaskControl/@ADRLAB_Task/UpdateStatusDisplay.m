function UpdateStatusDisplay(self)

if ~isvalid(self.statusFig)
    self.InitializeStatusDisplay;
end

set(self.timeDisp, 'String', sprintf('Elapsed Time %.2fs / %.0fs', toc(self.startTime), self.maxTime));
set(self.pellDisp, 'String', sprintf('Total Pellets %.2fg', self.totalPellets*self.pelletSize));
set(self.lapDisp, 'String', sprintf('Lap %.0f', self.totalLaps));
if self.curZone == -1
    set(self.statDisp, 'String', 'ZONE: ERROR');
elseif self.curZone == 0
    set(self.statDisp, 'String', '0/base zone');
else
    set(self.statDisp, 'String', sprintf('%d/%s', self.curZone, self.zoneNames{self.curZone}));
end
drawnow;

end
