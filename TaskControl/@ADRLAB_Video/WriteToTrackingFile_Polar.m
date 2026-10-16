function WriteToTrackingFile_Polar(V, theta, rho, t)

if ~isempty(V.trackingFP)
	fprintf(V.trackingFP, '%d %10.3f %4.3f %5.1f\n', V.camera.FramesAcquired, t, theta, rho);
end
