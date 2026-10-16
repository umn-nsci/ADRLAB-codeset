function CloseVideoFP(V)

if ~isempty(V.videoFP)
	close(V.videoFP);
    V.videoFP = [];
end

end
