function [ times_aligned ] = AlignTimesTwoClock( times, clock1, clock2 )
%ALIGNTIMESTWOCLOCK Aligns a list of times to a second clock given samples
%given a set of samples from each clock
%
% Uses the difference between two clocks at several samples to interpolate
% the difference at the given times and accordingly shift the times for
% alignment to the second clock. The samples for clock1 and clock2 must be
% as near to simultaneous as possible and the same length.
%
%   times: a length t sequence of times based on clock1
%   clock1: a length c sequence of time stamp samples from clock1
%   clock2: a length c sequence of time stamp samples from clock2
%
% Returns a length t sequence of times aligned to clock2


% What 1d interpolation mode to be used?
% pchip, linear, nearest (see interp1 for more)
FIT_MODE = 'linear';

% How to handle the tails of the interpolation
% minmax, limit the values to the minimum and maximum observed diff
% mean,   set the values to the mean observed diff
% nearest, set the values to the nearest value'
% nan, set the values to nan
TAIL_MODE = 'nearest';

timediff = clock1 - clock2;
timediff_attimes = interp1(clock1, timediff, times, FIT_MODE, 'extrap');

switch TAIL_MODE
    case 'minmax'
        mindiff = min(timediff);
        maxdiff = max(timediff);
        timediff_attimes(timediff_attimes > maxdiff) = maxdiff;
        timediff_attimes(timediff_attimes < mindiff) = mindiff;
    case 'mean'
        timediff_attimes(times < clock1(1) || times > clock1(end)) = mean(timediff); 
    case 'nearest'
        timediff_attimes(times < clock1(1)) = timediff(1);
        timediff_attimes(times > clock1(end)) = timediff(end);
    case 'nan'
        timediff_attimes(times < clock1(1) || times > clock1(end)) = nan;
end

times_aligned = times - timediff_attimes;

end

