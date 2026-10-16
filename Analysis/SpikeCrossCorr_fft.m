function [p,f] = SpikeCrossCorr_fft(cc)

% [p,f] = SpikeCrossCorr_fft(cc)
%
% INPUTS
%   cc: spike corr tsd from SpikeCrossCorr;
%
% OUTPUTS
%   fft power using fftshift (q.v. https://www.mathworks.com/help/matlab/ref/fft.html)
% 
% ADR 2025/09

arguments
    cc (1,1) {isa(cc, "tsd")}
end

fs = 1./cc.dt;
L = length(cc.time);
f = fs/L * (linspace(-L/2,L/2,L));

[nT,nC] = size(cc.D);

p = nan(nT,nC);
for iC = 1:nC
    p0 = fft(cc.D(:,iC));
    p0 = abs(fftshift(p0));
    p(:,iC) = p0;
end