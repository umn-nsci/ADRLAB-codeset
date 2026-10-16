function [theta_start, theta_half, theta_end, theta_tight, theta_broad] = Find_Theta_Peaks(lfp, options)

% [theta_start, theta_half, theta_end] = Find_Theta_Peaks(LFP, varargin)
%
% INPUTS: LFP
% OUTPUTS: theta_start, theta_half, theta_end 
%
% does its own filtering of LFP
%
% OPTIONS
%   theta_band_tight = [6 10];
%   filter_order = 1024;
%  
%    min_theta_step = 0.100;  % seconds
%    min_half_step  = 0.010; % seconds
%    max_theta_step = 0.400;  % seconds
%
%    speed_threshold = nan;
%    z = [];
%
%    theta_delta_threshold = 1;
%    delta_band = [0.5 4];
% 
%    time_restriction = {};
%       can be passed in as an nx2 matrix or as a 2 el cell array of {t0,t1}, 
%       forces theta start and theta end to be within these times
%
% ADR 2024

arguments
    lfp (1,1) {tsd};

    options.theta_band_tight = [6 10];
    options.theta_band_broad = [4 40];
    options.filter_order = 1024;

    options.min_theta_step = 0.100;  % seconds
    options.min_half_step  = 0.010; % seconds
    options.max_theta_step = 0.400;  % seconds

    options.speed_threshold = nan;
    options.z = [];

    options.theta_delta_threshold = nan;
    options.delta_band = [0.5 4];

    options.time_restriction = []; % can be passed in as an nx2 matrix or as a 2 el cell array of {t0,t1}, forces theta start and theta end to be within these times

    options.p2p = true;

end

% remove out of order timestamps
k = find(diff(lfp.T) < 0);
if ~isempty(k)
    lfp.T(k+1) = [];
    lfp.D(k+1) = [];
end

% filter 
theta_tight = FiltSig(lfp, options.theta_band_tight(1), options.theta_band_tight(2), options.filter_order);
theta_broad = FiltSig(lfp, options.theta_band_broad(1), options.theta_band_broad(2), options.filter_order);

if ~options.p2p
    theta_tight.D = -theta_tight.D;
    theta_broad.D = -theta_broad.D;
end

% find peaks in tight band
[~,peaks] = findpeaks(theta_tight.data);

% remove any peaks pairs that are too close
k = find(diff(theta_tight.T(peaks)) < options.min_theta_step);
peaks(k+1) = [];

% find trough in between peaks in LFP
nPeaks = length(peaks);
troughs = nan(nPeaks, 1);
for iP = 1:(nPeaks-1)
    [~,cycle_trough] = min(theta_broad.D(peaks(iP):peaks(iP+1)));
    troughs(iP) = cycle_trough + peaks(iP);
end

% find peaks in between troughs in LFP
for iP = 2:(nPeaks-1)
    [~,cycle_peak] = max(theta_broad.D(troughs(iP-1):troughs(iP)));
    peaks(iP) = cycle_peak + troughs(iP-1);
end

% fill theta start, half, and end
assert(peaks(1) < troughs(1));
theta_start = lfp.T(peaks(1:(end-1)));
theta_half = lfp.T(troughs(1:(end-1)));
theta_end = lfp.T(peaks(2:end));

%-----
% clean up / limits

% too short
if ~isnan(options.min_half_step)
    k = find(theta_end - theta_half < options.min_half_step | theta_half - theta_start < options.min_half_step);
    theta_start(k) = []; theta_half(k) = []; theta_end(k) = [];
end
 

% too long 
if ~isnan(options.max_theta_step)
    k = find(theta_end - theta_start > options.max_theta_step);
    theta_start(k) = []; theta_half(k) = []; theta_end(k) = [];
end

% running too slow (requires both speed_threshold and z
if ~isnan(options.speed_threshold) && ~isempty(options.z)
    dz = dxdt(options.z);
    k = find(abs(dz.data(theta_start)) < options.speed_threshold);
    theta_start(k) = []; theta_half(k) = []; theta_end(k) = [];
end

% delta threshold
if ~isnan(options.theta_delta_threshold)
    [~,theta_amp] = InstSig(lfp, options.theta_band_tight(1), options.theta_band_tight(2), options.filter_order);
    [~,delta_amp] = InstSig(lfp, options.delta_band(1), options.delta_band(2), options.filter_order);
    theta_delta_ratio = theta_amp.data(theta_start)./delta_amp.data(theta_start);
    k = theta_delta_ratio < options.theta_delta_threshold;
    theta_start(k) = []; theta_half(k) = []; theta_end(k) = [];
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
    k = false(size(theta_start));
    for iT = 1:length(t_start)
        k = k | (theta_start > t_start(iT) & theta_end < t_end(iT));
    end
    theta_start = theta_start(k); theta_half = theta_half(k); theta_end = theta_end(k);
end

if ~options.p2p  % return back so they get returned correctly
    theta_tight.D = -theta_tight.D;
    theta_broad.D = -theta_broad.D;
end
