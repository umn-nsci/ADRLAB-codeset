function InitializeVideoFP(V, videoFN)

V.videoFP = VideoWriter(videoFN, 'Grayscale AVI');

if isempty(V.videoFP)
	error('Cannot open video file %s.', videoFN);
else
	fprintf('Writing video to <<%s>>.\n', videoFN);
end

open(V.videoFP);

end