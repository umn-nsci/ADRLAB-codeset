function phase = Phase_from_Q(Q, options)

arguments
    Q (1,1) {ctsd}

    options.filter = "theta"; % either "theta", "SWR", or a frequency range
    options.filterorder = 256;
end

% get filter
if ischar(options.filter) || isstring(options.filter)
    switch options.filter
        case "theta"
            bandpass = [6 10];
        case "SWR"
            bandpass = [140 200];
        otherwise
            error("Unknown filter option: %s\n", options.filter);
    end
else
    assert(all(isfinite(options.filter)));
    assert(numel(options.filter)==2);
    assert(options.filter(2) > options.filter(1));
    bandpass = options.filter;
end

Q.D = full(Q.D);
Qfilt = FiltSig(Q, bandpass(1), bandpass(2), options.filterorder);
[pc, pscore, platent] = pca(Qfilt.data);
phase = atan2(pscore(:,2), pscore(:,1));
phase = tsd(Q.time, phase);

