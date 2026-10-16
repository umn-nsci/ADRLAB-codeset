% Task control inititalize video
function InitializeVideo(self)

videoFN = fullfile(self.homeDirectory, strcat(self.SSN, '-FPT-video.avi'));
trackingFN = fullfile(self.homeDirectory, strcat(self.SSN, '-FPT-tracking.csv'));

self.video.InitializeCamera;

self.video.videoParms.level = self.videoParmsLevel;
self.video.videoParms.useLED = true;

OK = false;
while (~OK)
    self.IM0 = self.video.GetFrame;
    OK = self.video.TestTracking;
end

self.video.InitializeVideoFP(videoFN);
self.video.InitializeTrackingFP(trackingFN);

end
