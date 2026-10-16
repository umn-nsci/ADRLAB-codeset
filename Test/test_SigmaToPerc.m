function test_SigmaToPerc
% Tests the SigmaToPerc function
%
% May 2018
% Brendan Hasz
% haszx010@umn.edu

% Test SigmaToPerc
S = [-Inf -1 0 3 Inf];
P = SigmaToPerc(S);
assert(all(size(P)==size(S)))
assert(P(1)==0)
assert(abs(P(2)-0.15865525393) < 1e-10)
assert(P(3)==0.5)
assert(abs(P(4)-0.99865010196) < 1e-10)
assert(P(5)==1)

% Check compatibility with PercToSigma
Pos = [0 0.25 0.5 0.7 0.99 1];
for iP = 1:length(Pos)
    Po = Pos(iP);
    S = PercToSigma(Po);
    P = SigmaToPerc(S);
    assert(P==Po)
end

end
