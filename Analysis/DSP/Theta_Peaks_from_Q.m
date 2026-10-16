function [cycle_start, cycle_half, cycle_end] = Theta_Peaks_from_Q(Q, options)

arguments
    Q (1,1) {ctsd}

    options.filter = "theta"; % passed to Phase_from_Q
    options.filterorder = 256;

    options.cycle_phase_start = pi/2;
    options.cycle_phase_half = -pi/2;

    options.cycle_min = 0.05;
    options.cycle_max = 0.5;

    options.speed_threshold = nan;
    options.z = [];

    options.time_restriction = []; % can be passed in as an nx2 matrix or as a 2 el cell array of {t0,t1}, forces theta start and theta end to be within these times

end

% ====== get phase from Q
phase = Phase_from_Q(Q, filter=options.filter, filterorder = options.filterorder);

% ====== find transitions
    function T = find_transition(threshold)
        a = phase.data > threshold;
        b = diff(a);
        c = find(b==-1);
        T = phase.T(c);
    end

% cycle start and end
cycle_start = find_transition(options.cycle_phase_start);
cycle_end = cycle_start(2:end);
cycle_start = cycle_start(1:(end-1));

% cycle half
half_transition = find_transition(options.cycle_phase_half);
cycle_half = (cycle_end + cycle_start)/2;
k = false(length(cycle_start));
for iT = 1:length(cycle_start)
    f = find(half_transition > cycle_start(iT) & half_transition < cycle_end(iT));
    if isscalar(f)
        cycle_half(iT) = half_transition(f);
        k(iT) = true;
    end
end
cycle_start = cycle_start(k);
cycle_half = cycle_half(k);
cycle_end = cycle_end(k);

% ======
% clean up / limits

% too short
if ~isnan(options.cycle_min)
    k = (cycle_end - cycle_start) < options.cycle_min;
    cycle_start(k) = []; cycle_half(k) = []; cycle_end(k) = [];
end

% too long
if ~isnan(options.cycle_max)
    k = (cycle_end - cycle_start) > options.cycle_max;
    cycle_start(k) = []; cycle_half(k) = []; cycle_end(k) = [];
end

% running too slow (requires both speed_threshold and z
if ~isnan(options.speed_threshold) && ~isempty(options.z)
    dz = dxdt(options.z);
    k = find(abs(dz.data(cycle_start)) < options.speed_threshold);
    cycle_start(k) = []; cycle_half(k) = []; cycle_end(k) = [];
end

% time restriction
time_restriction = options.time_restriction;
if ~isempty(time_restriction)
    if isa(time_restriction, 'double') && size(time_restriction,2)==2
        t_start = time_restriction(:,1);
        t_end = time_restriction(:,2);
    elseif iscell(time_restriction) && length(time_restriction)==2
        t_start = time_restriction{1};
        t_end = time_restriction{2};
    else
        error('Unrecognized time restriction format.');
    end
    k = false(size(cycle_start));
    for iT = 1:length(t_start)
        k = k | (cycle_start > t_start(iT) & cycle_end < t_end(iT));
    end
    cycle_start = cycle_start(k); cycle_half = cycle_half(k); cycle_end = cycle_end(k);
end

end