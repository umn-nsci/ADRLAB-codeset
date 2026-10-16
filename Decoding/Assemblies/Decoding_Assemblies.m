function B = Decoding_Assemblies(A, TC, varargin)

% B = Decoding_A_by_TC(A, TC, parms)
% 
% Returns A * TC in a "decoding structure format"
%
% INPUTS
%   A - tsd of assemblies built from Q matrix
%   TC - Tuning Curves
%
% PARMS
%   zscore_assemblies = true
%
% ADR 2024-12

zscore_assemblies = true;
process_varargin(varargin);

[nT, nC] = size(A.data);
binshape = size(TC.Hn);
assert(binshape(1) == nC, 'assemblies and tuning curves don''t match.');

% normalize A
if zscore_assemblies
    Z = zscore(A.data);
end

Hn = reshape(TC.Hn, nC, []);
pxs_data = A.data * Hn;
pxs_data = reshape(pxs_data, [nT, binshape(2:end)]);

B.pxs = tsd(A.time, pxs_data);
B.min = TC.min;
B.max = TC.max;
B.nBin = TC.nBin;

