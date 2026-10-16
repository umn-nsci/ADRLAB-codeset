function InitializeTrackingFP(V, trackingFN)

V.trackingFP = fopen(trackingFN, 'wt');

if V.trackingFP<0
    fprintf('Cannot open %s.\n', trackingFN);
else
	fprintf('Writing tracking data to << %s >>.\n', trackingFN);
end

%print the column headers, 
fprintf(V.trackingFP, 'Frame   T   X   Y\n');

end



