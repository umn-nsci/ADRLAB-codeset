function [gamma_start, gamma_end] = Find_Gamma_Cycles(lfp, options)

% [gamma_start, gamma_end] = Find_Gamma_Peaks(LFP, varargin)
%
% INPUTS: LFP
% OUTPUTS: gamma_start, gamma_end
%
% does its own filtering of LFP
%
% OPTIONS
%   gamma_band = [30 100];
%   filter_order = 1024;
%  
%    min_gamma_step = 0.010;  % seconds
%    max_gamma_step = 0.050;  % seconds
%
%    speed_threshold = nan;
%    z = [];
%
%    theta_delta_threshold = 1;
%    delta_band = [0.5 4];
% 
%    time_restriction = {};
%       can be passed in as an nx2 matrix or as a 2 el cell array of {t0,t1}, 
%       forces gamma start and gamma end to be within these times
%
% ADR 2024

arguments
    lfp (1,1) {tsd};

    options.gamma_band = [30 100];
    options.filter_order = 1024;

    options.min_gamma_step = 0.010;  % seconds
    options.max_gamma_step = 0.050;  % seconds

    options.speed_threshold = nan;
    options.z = [];

    options.theta_delta_threshold = nan;
    options.theta_band = [6 10];
    options.delta_band = [0.5 4];

    options.time_restriction = {}; % can be passed in as an nx2 matrix or as a 2 el cell array of {t0,t1}, forces theta start and theta end to be within these times

    options.p2p = true;

end

% remove out of order timestamps
k = find(diff(lfp.T) < 0);
if ~isempty(k)
    warning('Removing %d out of order timestamps.', length(k));
    lfp.T(k+1) = [];
    lfp.D(k+1) = [];
end

% filter 
gamma = FiltSig(lfp, options.gamma_band(1), options.gamma_band(2), options.filter_order);

if ~options.p2p
    gamma.D = -gamma.D;
end

% find zero crossings
zc = find((gamma.D(1:(end-1)) < 0) & (gamma.D(2:end) > 0));
gamma_start = gamma.T(zc(1:(end-1)));
gamma_end = gamma.T(zc(2:end));

%-----
% clean up / limits

% remove any peaks pairs that are too close
if ~isnan(options.min_gamma_step)
    k = find(gamma_end - gamma_start < options.min_gamma_step);
    gamma_start(k) = []; gamma_end(k) = [];
end

% too long
if ~isnan(options.max_gamma_step)
    k = find(gamma_end - gamma_start > options.max_gamma_step);
    gamma_start(k) = []; gamma_end(k) = [];
end

% running too slow (requires both speed_threshold and z
if ~isnan(options.speed_threshold) && ~isempty(options.z)
    dz = dxdt(options.z);
    k = find(abs(dz.data(gamma_start)) < options.speed_threshold);
    gamma_start(k) = []; gamma_end(k) = [];
end

% delta threshold
if ~isnan(options.theta_delta_threshold)
    [~,theta_amp] = InstSig(lfp, options.theta_band(1), options.theta_band(2), options.filter_order);
    [~,delta_amp] = InstSig(lfp, options.delta_band(1), options.delta_band(2), options.filter_order);
    theta_delta_ratio = theta_amp.data(gamma_start)./delta_amp.data(gamma_start);
    k = theta_delta_ratio < options.theta_delta_threshold;
    gamma_start(k) = []; gamma_end(k) = [];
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
    k = false(size(gamma_start));
    for iT = 1:length(t_start)
        k = k | (gamma_start > t_start(iT) & gamma_start < t_end(iT));
    end
    gamma_start(~k) = []; gamma_end(~k) = [];
end