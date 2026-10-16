function [c,f,c1,c2] = CrossMasimore(LFP1, LFP2, options)

% [c,f,c1,c2] = CrossMasimore(LFP1, LFP2, options)
% 
% Inputs
%  LFP1, LFP2 : LFP tsd with same times
%
% Outputs
%  c : Masimore matrix for LFP1 x LFP2 : cross-correlation of f(LFP1) x f(LFP2) for all f
%  f : frequencies used
%  c1 : Masimore matrix for LFP1 x LFP1 
%  c2 : Masimore matrix for LFP2 x LFP1
%
% Options
%  f = 1:300
%  window = 2048
%  overlap = 0
%
% calculates fs from dt in LFP1.
% LFP1.t must equal LFP2.t
%
% ADR 2025-10

arguments
    LFP1 (1,1) {tsd}
    LFP2 (1,1) {tsd}

    options.f (1,:) {double} = 1:300;
    options.window (1,1) {double} = 2048;
    options.overlap (1,1) {double} = 0;
end

assert(all(LFP1.time == LFP2.time));

f = options.f;
fs = 1./LFP1.dt;

[~,~,~,p1] = spectrogram(LFP1.data, options.window, options.overlap, f, fs);
[~,~,~,p2] = spectrogram(LFP2.data, options.window, options.overlap, f, fs);

c1 = corrcoef(p1');
c2 = corrcoef(p2');

c = nan(length(f), length(f));
for iF1 = f
    for iF2 = f
        c0 = corrcoef(p1(iF1,:), p2(iF2,:));
        c(iF1, iF2) = c0(2);
    end
end