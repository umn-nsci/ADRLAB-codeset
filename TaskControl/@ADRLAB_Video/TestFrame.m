function [t,x,y,IM] = TestFrame(V)
% Track the rat on the track by subtracting current image from base image

assert(~isempty(V.camera));

% Get time, frame#, and current frame
t = toc(V.videoParms.startTime);
IM = V.GetFrame();

end