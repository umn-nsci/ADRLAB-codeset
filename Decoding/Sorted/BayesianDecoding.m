function R = BayesianDecoding(Q, TC)

% R = BayesianDecoding(Q, TC)
% 
% Constructs P(x|s) using BayesianDecoding
% P(x|s) = P(s|x) * P(x)/P(s) 
%
% ASSUMES 
%   1. cells are independent
%   2. cells are Poisson
%   3. P(x) is uniform
%
% INPUTS
% 
%   Q - tsd of firing rates by time - see MakeQfromS
%   TC - output of TuningCurves
%
% ADR/JS 2011-12
% ADR 2024-12 changed H to Hn, no longer normalizes H
% ADR 2026 changed to work with TuningCurves_C class

% Check version (implicit expansion only in versions >= R2016b aka v9.1)
% GWD 2020-07-20 Updated nansum across cells to Dim 1 because if there is
% only one cell matlab is stupid.

assert(isa(TC, "TuningCurves_C") || ...
    (isstruct(TC) && isfield(TC, 'Hn')), 'TC must have an Hn field.');

[vers, ~] = version;
if num2str(vers(1:3))<9.1
    warning('Implicit expansion works only in versions >= R2016b aka v9.1, see lines 56 and 64');
end

epsilon = 1e-100;
%---------------------
% PREP
%---------------------
assert(size(TC.Hn,1)==size(Q.data(),2), 'nCells does not match');

Q0 = full(Q.data()'); % -> cells by time
[nC, nT] = size(Q0);

shape = size(TC.Hn); nB = prod(shape(2:end));
TC0 = reshape(TC.Hn, nC, nB);

%-----------------
% Assume uniform occupancy
%-----------------
Px = 1/nB;

%---------------
% by bin
%---------------
pxs = nan(nT, nB);
for iB = 1:nB
    if TC.Occ(iB)
        tempProd = nansum(Q0.*log(epsilon + TC0(:,iB)),1); % added epsilon (2026-03-03 ADR)
        %tempProd = nansum(Q0.*repmat(log(TC0(:,iB)),1,nT)); %for versions <R2016b
        tempSum = exp(-Q.dt()*nansum(TC0(:,iB)));
        pxs(:,iB) = exp(tempProd)*tempSum*Px;
    end
end

% Normalize
pxs = pxs./nansum(pxs,2);
%for iT = 1:nT %use this for versions <R2016b
%    pxs(iT,:) = pxs(iT,:)./nansum(pxs(iT,:));
%end

pxs = reshape(pxs, [nT shape(2:end)]);
pxs = tsd(Q.range(), pxs);
R.pxs = pxs;
R.min = TC.min;
R.max = TC.max;
R.nBin = TC.nBin;