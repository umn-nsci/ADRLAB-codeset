function [th, x, NV, V, iph] = HalfGaussVteThresh(varargin)
% Finds the VTE/non-VTE IdPhi threshold by fitting a gaussian to data 
% reflected around the peak, and considering VTE as the remainder.
%
% [th, x, NV, V] = FindVteThreshold(IdPhi, [x])
%
% INPUT
%   Raw data:
%       1) vector of IdPhi values
%  OR
%   Counts:
%       1) vector of IdPhi counts in each bin
%       2) vector of bin centers
%  OR
%   Histogram:
%       1) vector of proportion IdPhi samples in each bin
%       2) vector of bin centers
%
% OUTPUT
%   th - the VTE/non-VTE threshold (IdPhi above this value is VTE)
%   x - bin centers used for the histogram
%   NV - proportion of non-VTE IdPhis (corresponding to x)
%   V - proportion of VTE IdPhis (corresponding to x)
%   iph - prop. of all IdPhi values (corresponding to x)
%
% Brendan Hasz
% Aug 2016
% ADR Lab

% Get IdPhi PDF from input
if length(varargin)==1 %passed raw IdPhi values
    IdPhi = varargin{1};
    x = linspace(min(IdPhi), max(IdPhi), 100);
    iph = hist(IdPhi, x);
    iph = iph/sum(iph);
elseif length(varargin)==2 %passed counts or hist
    iph = varargin{1};
    x = varargin{2};
    if sum(iph)~=1 %passed counts
        iph = iph/sum(iph);
    end
else
    error(['Invalid inputs to FindVteThreshold.  ' ...
           'Usage: [th, x, NV, V] = FindVteThreshold(IdPhi, [x])'])
end

% Find peak
ipp = power(iph, 5);
peak = sum(x.*(ipp/sum(ipp)));  %IdPhi value of peak via weighted average
[~, pind] = min(abs(x-peak));   %index of peak

% Reflect around peak
if pind<=length(x)/2 %peak is on left side of dist
    refl = [iph(1:pind), iph(pind:-1:1), zeros(1,2*(length(x)/2-pind))];
else %peak is on right side of dist
    refl = [iph(1:pind), iph(pind:-1:(2*(pind-length(x)/2))+1)];
end

% Fit gaussian to reflection
[xData, yData] = prepareCurveData(x, refl);
ft=fittype('gauss1'); opts=fitoptions(ft); opts.Display='Off';
opts.Lower = [-Inf -Inf 0]; %use not-stupid init params:
opts.StartPoint = [iph(pind) peak std(x, iph)]; %y-scale, x-off, x-scale
opts.Upper = [Inf Inf Inf];
[fr, ~] = fit(xData, yData, ft, opts);
NV = fr.a1 * exp(-power(((x-fr.b1)/fr.c1),2)); %fit gaussian of non-VTE

% Subtract not-VTE from the distribution
V = iph;  V(1:pind) = 0;
V = max(0, V-NV); %histogram of IdPhi during VTE
NV = iph - V; %subtract back to get hist of IdPhi during non-VTE

% Find theoretical VTE/non boundary based on where cumulative dists swap
%SNV = cumsum(NV)/sum(NV); %cumulative proportion of non-VTE events
%SV = cumsum(V)/sum(V); %cumulative prop. of VTE events
%th = x(find(SV>(1-SNV),1)); %IdPhi value where VTE is greater
th = x(find(cumsum(V)>(sum(NV)-cumsum(NV)),1)); %actually you don't want to normalize

end
