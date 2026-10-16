function phase = ThetaPhase_fromPeaks(t, theta_start, theta_half, theta_end)

% phase = ThetaPhase_fromPeaks(t, theta_start, theta_half, theta_end)

assert(numel(theta_start)==numel(theta_half));
assert(numel(theta_half)==numel(theta_end));

d = nan(size(t));
for iT = 1:numel(theta_start)
    i0 = binsearch(t, theta_start(iT));
    i1 = binsearch(t, theta_half(iT));
    i2 = binsearch(t, theta_end(iT));
    d(i0:i1) = linspace(-pi,0,i1-i0+1);
    d(i1:i2) = linspace(0,pi,i2-i1+1);
end
 
phase = tsd(t,d);