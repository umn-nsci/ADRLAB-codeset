function [cc, shuff, z, z0] = SpikeCrossCorr(S1, S2, dt, nBins, options)

% [cc, shuff, z_cc, z_shuff] = SpikeCrossCorr(S1, S2, dt, nBins)
%
% INPUTS
%    S1, S2: ts objects (cell spike times)
%    dt : size of each bin of histogram (in same unit as ts times, i.e. seconds)
%    nBins: number of bins to use (if fourth argument is scalar, window = -nBins*dt to +nBins*dt
%
% OUTPUTS
%    cc : tsd (times, data)
%    shuff : tsd (times, data)
%    z_cc : z-scored of cc against shuff of that moment in time.
%    z_shuff : z-scored of shuff against shuff of that moment in time
%
% requires classic CrossCorr.c code from MClust (now included in codeset 2025)
%
% ADR 2025
%
% added z scored output

arguments
    S1 (1,1) ts;
    S2 (1,1) ts;
    dt (1,1) double;
    nBins double

    options.nShuffles = 10;
    options.shuffle_by_ISI = true;  % if false, just picks n random times
end

[ccd, cct] = CrossCorr(S1.data, S2.data, dt, nBins);
cc = tsd(cct, ccd);

if nargout > 1 && options.nShuffles > 0
    shuff = nan(length(cct), options.nShuffles);
    t0 = min(S1.starttime, S2.starttime + cct(1));
    t1 = max(S1.endtime, S2.endtime + cct(end));
    ISI = diff([t0; S2.data(); t1]);

    for iS = 1:options.nShuffles
        if options.shuffle_by_ISI
            this_shuffle = cumsum(ISI(randperm(length(ISI)))) + t0;
        else
            this_shuffle = t0 + rand(length(S2),1) * (t1 - t0);
        end
        shuff(:,iS) = CrossCorr(S1.data, this_shuffle, dt, nBins);
    end
    shuff = tsd(cct, shuff);
end

if nargout > 2 && options.nShuffles > 0
    mu = mean(shuff.data,2,"omitnan");
    sigma = std(shuff.data,[],2,"omitnan");
    z = tsd(cc.time, (cc.data - mu)./sigma);
    z0 = tsd(cc.time, (shuff.data - mu)./sigma);
end

end

% ===============
function testing
%%
clf; clc
t = (1:10000)';
S1 = ts(t);
S2 = ts(t + 0.1+ 0.01*randn(size(t)));
%S2 = ts(t);

[cc,shuff] = SpikeCrossCorr(S1,S2,0.01,100);
bar(cc.time, cc.data); hold on
plot(shuff.time, shuff.data);
xline(0, 'k');
title(num2str(sum(cc.D)));
xlabel('> 0 --> S2 spike follows S1 spike')
end
