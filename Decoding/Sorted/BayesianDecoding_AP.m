function B = BayesianDecoding_AP(Q, dt, TC, options)

% B = BayesianDecoding_AP(Q, dt, TC)
% Bayesian decoding by activity packet
% 
% Returns a Bayesian Decoding structure (compatible with BayesianDecoding_2D object)
%
% ADR 2026-02-25

arguments

    Q
    dt
    TC

    options.normalize_FR = true;
    options.normalize_pxs = true;
end

if isa(Q, 'ctsd')
    Q = tsd(Q.time, full(Q.data));
end
assert(isa(Q, 'tsd'));
[nT, nC] = size(Q.data);
assert(size(TC.Hn,1)==nC);

% dt
nT = numel(Q.time);
if isscalar(dt)
    dt = repmat(dt, nT, 1);
end
assert(numel(dt)==nT);

% Convert Q matrix to FR
Q.D = Q.D .* dt;

% normalize firing rate, so that we're not dominated by high firing cells
if options.normalize_FR
    mQ = mean(Q.D, 1);
    Q.D = Q.D ./ (mQ + eps);
end

% activity packet = Q * TC
dim = size(TC.Hn);
Hn = reshape(TC.Hn, nC, []); 
AP = Q.D * Hn;
if options.normalize_pxs
    mAP = sum(AP, 2, 'omitnan');
    AP = AP ./ mAP;
end
AP = reshape(AP, [nT dim(2:end)]);

% package up
B.pxs = tsd(Q.T, AP);
B.min = TC.min;
B.max = TC.max;
B.nBin = TC.nBin;