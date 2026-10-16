function InitializeCamera(V, varargin)

global CameraWinVideoObject

fprintf('Initializing Camera...');
ShowPreview = false;
process_varargin(varargin);

%V.camera = videoinput('winvideo', 2, 'MJPG_1280x720');
%vid = videoinput('winvideo', 2, 'MJPG_1024x576');
V.camera = videoinput('winvideo', 1, 'YUY2_720x480');
%V.camera = videoinput('gentl',1);
CameraWinVideoObject = V.camera;

V.camera.ReturnedColorSpace='grayscale';

%triggerconfig(V.camera, 'immediate');
triggerconfig(V.camera, 'manual')
set(V.camera,'TriggerRepeat',Inf);
V.camera.FramesPerTrigger = 1;

if ShowPreview
	V.videoParms.hImagePreview = preview(V.camera);
end

vR = V.camera.VideoResolution;
[V.videoParms.X,V.videoParms.Y] = ndgrid(1:vR(2),1:vR(1));

start(V.camera);
V.videoParms.startTime = tic;
pause(1);
disp('...camera initialized');

end

