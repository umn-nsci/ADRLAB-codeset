function CloseTrackingFP(V)

if ~isempty(V.trackingFP)
	fclose(V.trackingFP);
    V.trackingFP = [];
end

end
