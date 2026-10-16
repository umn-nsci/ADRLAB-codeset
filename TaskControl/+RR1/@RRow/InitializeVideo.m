% RRow Initialize Video
function InitializeVideo(self)
videoFN = fullfile(self.videoDirectory, sprintf('%s-%s-FPT-video', ...
    self.SSN, self.taskName));
trackingFN = fullfile(self.behavDirectory, sprintf('%s-%s-FPT-tracking.csv', ...
    self.SSN, self.taskName));

self.video.InitializeCamera;

% OK = false;
% while (~OK)
%     self.IM0 = self.video.GetFrame;
%     OK = self.video.TestTracking;
% end
self.IM0 = self.video.GetFrame;
% self.video.baseFrame = self.IM0;
camName = get(self.video.camera, 'name');

if ~self.video.videoParms.useLED 
    if strncmp(camName, 'YUY2_720x480', 12)
        self.video.videoParms.areathresh = .0002;
        self.video.videoParms.level = .10;
    else
        self.video.videoParms.areathresh = .002;
        self.video.videoParms.level = .1;
    end
    self.video.baseFrame = self.video.GetFrame;
else
    self.video.videoParms.level = self.videoParmsLevel;

end

self.video.InitializeVideoFP(videoFN);
self.video.InitializeTrackingFP(trackingFN);

end
