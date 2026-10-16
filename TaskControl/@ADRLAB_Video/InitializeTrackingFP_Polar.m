function InitializeTrackingFP_Polar(V, trackingFN)

V.trackingFP = fopen(trackingFN, 'wt');

if V.trackingFP<0
    fprintf('Cannot open %s.\n', trackingFN);
else
	fprintf('Writing tracking data to << %s >>.\n', trackingFN);
end

%print the column headers, and the offset from video initialization
%(so all T values in this file are vidStartTime+offset+T(i)
fprintf(V.trackingFP, 'Frame   T   Theta   Rho\n');

end



