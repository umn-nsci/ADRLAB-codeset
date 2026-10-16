function WriteToVideoFile(V, IM)

if ~isempty(V.videoFP)
	writeVideo(V.videoFP, IM);
end

end