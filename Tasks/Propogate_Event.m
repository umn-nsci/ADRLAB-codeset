function w = PropogateEvent(T0, E, T, direction)

% w = KDRD_PropogateEvent(T0, E, T, D)
% 
% propogates an event E to times T in direction D
%
% Inputs:
%     T0 = times of events
%     E = events (must match size to T0)
%     T = times to propogate to
%     D = direction (+1, 'forward', 'fwd') or (-1, 'backward', 'bwd')
%
% Example calls:
%     KDRD_PropogateEvent(tsd(sd.KD.TD.leave_WZ, sd.KD.TD.skip), sd.KD.z.time, +1)
%
% ADR 2024-02-06

switch direction
    case {+1, 'forward', 'fwd'}
        interp_method = 'previous';
    case {-1, 'backward', 'bwd'}
        interp_method = 'next';
    otherwise
        error('Unknown direction');
end

assert(all(size(T0)==size(E)));
k = ~isnan(T0);
T0 = T0(k);
E = E(k);

wD = interp1(T0, double(E), T, interp_method);

w = tsd(T, wD);
