function [R, M] = restrictdata(tsa, dmin, dmax)

% [R, M] = restrictdata(tsa, dmin, dmax)
% Returns a new tsd R so that only D.Data is between 
%     two values [dmin, dmax)
% and a second tsd M that describes the mask of the original
%      tsd

mask = tsa.D >= dmin & tsa.D < dmax;
M = tsd(tsa.T, mask);
R = tsd(tsa.T(mask), tsa.D(mask));