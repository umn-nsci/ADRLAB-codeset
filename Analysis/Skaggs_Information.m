function I = Skaggs_Information(TC)

% I = Skaggs_Information(TC)
%
% implements Skagg's information applied to a TuningCurves object/structure
%
% information content = \sum_i p_i(R_i/R)log2(R_i/R)

assert(isa(TC, "TuningCurves_C") || (isfield(TC, 'Occ') && isfield(TC, 'Hn')));

nC = size(TC.Hn,1);
p_i = TC.Occ(:) / nansum(TC.Occ(:));
R_i = reshape(TC.Hn, nC, []);
RiR = R_i ./ nansum(R_i,2);

RiR(isnan(RiR)) = 0;

I = -(RiR .* log2(RiR+eps)) * p_i;
