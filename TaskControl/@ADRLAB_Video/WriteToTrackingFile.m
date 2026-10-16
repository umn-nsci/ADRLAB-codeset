function WriteToTrackingFile(V, x, y, t)

if ~isempty(V.trackingFP)
	fprintf(V.trackingFP, '%d %10.3f %4.0f %4.0f\n', V.camera.FramesAcquired, t, x, y);
end
