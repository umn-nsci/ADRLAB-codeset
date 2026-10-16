function InitializeStatusDisplay(self)

self.statusFig = figure;
clf;

kwargs = {'Parent', self.statusFig, 'Style', 'text', 'units', 'normalized', ...
    'FontSize', 18, 'String'};
self.timeDisp = uicontrol(kwargs{:}, 'Elapsed Time', 'Position', [0.15 0.6 0.7 0.1]);
self.lapDisp = uicontrol(kwargs{:}, 'Laps Completed', 'Position', [0.15 0.5 0.7 0.1]);
self.pellDisp = uicontrol(kwargs{:}, 'Total Pellets', 'Position', [0.15 0.4 0.7 0.1]);
self.statDisp = uicontrol(kwargs{:}, 'Status', 'Position', [0.15 0.3 0.7 0.1]);

if self.FLAG_allowPause
    self.ui_PauseButton = uicontrol('Parent', self.statusFig, 'Style', 'togglebutton', 'Value', 0, 'String', 'Pause', ...
       'units', 'normalized', 'Position', [0.75 0.1 0.1, 0.1], 'Callback', {@ADRLAB_Task.PauseButtonToggled, self});    
end

end

