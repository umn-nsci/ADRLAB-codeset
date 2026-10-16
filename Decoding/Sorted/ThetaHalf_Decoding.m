function BD = ThetaHalf_Decoding(sd, z, theta_signal, options)

arguments
    sd
    z
    theta_signal

    options.S = sd.S;

    options.theta_by {ismember(options.theta_by, ["lfp", "Q"])} = "lfp";
    options.p2p = true;

    options.z_min = min(z.data);
    options.z_max = max(z.data);
    options.z_bins = 64;

    options.speed_threshold = nan;
    options.theta_delta_threshold = 1;
    options.time_restriction = [sd.ExpKeys.TimeOnTrack sd.ExpKeys.TimeOffTrack];


end

S = options.S;

% theta halves
switch options.theta_by
    case "lfp"
        [theta.start, theta.half, theta.end] = Find_Theta_Peaks(theta_signal, ...
            speed_threshold=options.speed_threshold, z=z, ...
            theta_delta_threshold=options.theta_delta_threshold, ...
            time_restriction=options.time_restriction, ...
            p2p = options.p2p);
    case "Q"
        [theta.start, theta.half, theta.end] = Theta_Peaks_from_Q(theta_signal, ...
            speed_threshold=options.speed_threshold, z=z, ...
            time_restriction=options.time_restriction);
end
t0 = ["start", "half"]; t1 = ["half", "end"];


% decoding
for iG = 1:2
    Q = MakeQfromS_timebins(S, theta.(t0(iG)), theta.(t1(iG)));

    TC = TuningCurves(S, {{z, options.z_min, options.z_max, options.z_bins}});
    B = BayesianDecoding(Q, TC);

    BD.(t0(iG)) = Align_Bayesian_Decoding(B, {z});  
end