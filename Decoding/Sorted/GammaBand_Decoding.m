function BD = GammaBand_Decoding(sd, z, lfp, options)

arguments
    sd
    z
    lfp

    options.S = sd.S;

    options.z_min = min(z.data);
    options.z_max = max(z.data);
    options.z_bins = 64;

    options.gamma_lo = [25 55];
    options.gamma_hi = [70 140];

    options.speed_threshold = nan;
    options.theta_delta_threshold = 1;
    options.time_restriction = [sd.ExpKeys.TimeOnTrack sd.ExpKeys.TimeOffTrack];

    options.p2p = true;
end

gamma_band.lo = options.gamma_lo;
gamma_band.hi = options.gamma_hi;

S = options.S;

% gamma bands
for gb = ["lo", "hi"]
[G.(gb).s, G.(gb).e] = Find_Gamma_Cycles(lfp, ...
    gamma_band=gamma_band.(gb), ...
    min_gamma_step=1/gamma_band.(gb)(2), ...
    max_gamma_step = 1/gamma_band.(gb)(1), ...
    speed_threshold=options.speed_threshold, z=z, ...
    theta_delta_threshold=options.theta_delta_threshold, ...
    time_restriction=options.time_restriction, ...
    p2p = options.p2p);
end

% decoding
for gb = ["lo", "hi"]
    Q = MakeQfromS_timebins(S, G.(gb).s, G.(gb).e);

    TC = TuningCurves(S, {{z, options.z_min, options.z_max, options.z_bins}});
    B = BayesianDecoding(Q, TC);

    BD.(gb) = Align_Bayesian_Decoding(B, {z});  
end