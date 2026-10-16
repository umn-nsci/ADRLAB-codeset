function test_PercToSigma
% Tests the PercToSigma function
%
% May 2018
% Brendan Hasz
% haszx010@umn.edu

% Given just percentile - scalar
P = 1;
S = PercToSigma(P);
assert(isscalar(S));
assert(S==Inf);
P = 0.5*(1+erf(1/sqrt(2)));
S = PercToSigma(P);
assert(isscalar(S));
assert(S==1);
P = 0.5;
S = PercToSigma(P);
assert(isscalar(S));
assert(S==0);
P = 0.5*(1+erf(-1/sqrt(2)));
S = PercToSigma(P);
assert(isscalar(S));
assert(S==-1);
P = 0;
S = PercToSigma(P);
assert(isscalar(S));
assert(S==-Inf);

% Given just percentile - vector
P = [1 0.5*(1+erf(1/sqrt(2))) 0.5 0.5*(1+erf(-1/sqrt(2))) 0];
S = PercToSigma(P);
assert(all(size(S)==[1 5]))
assert(all(S==[Inf 1 0 -1 -Inf]))

% Given just percentile - matrix
P = [1 0.5*(1+erf(1/sqrt(2))) 0.5 0.5*(1+erf(-1/sqrt(2))) 0; ... 
     0 0.5 1 0.5*(1+erf(-1/sqrt(2))) 0.5*(1+erf(1/sqrt(2)))];
S = PercToSigma(P);
assert(all(size(S)==[2 5]))
assert(all(S(1,:)==[Inf 1 0 -1 -Inf]))
assert(all(S(2,:)==[-Inf 0 Inf -1 1]))

% Given reference distribution with scalar data inside reference dist
D = 2;
R = [1 3];
S = PercToSigma(D, R);
assert(isscalar(S))
assert(S==0)

% Given reference distribution with scalar data outside reference dist
D = 4;
R = [1 2 3];
S = PercToSigma(D, R);
assert(isscalar(S))
assert(S==2)

% Given reference distribution with per-column vector data
D = [0 7]';
R = [[1 2 3]' [4 5 6]'];
S = PercToSigma(D, R);
assert(all(size(S)==[2 1]))
assert(S(1)==-2)
assert(S(2)==2)

% Given reference distribution with per-row vector data
D = [0 7];
R = [1 2 3; 4 5 6];
S = PercToSigma(D, R);
assert(all(size(S)==[1 2]))
assert(S(1)==-2)
assert(S(2)==2)

% Given reference distribution with non-matching data
D = [-1 0 5];
R = [1 2; 3 4];
S = PercToSigma(D, R);
assert(all(size(S)==[1 3]))
assert(S(1)==(-1-2.5)/std([1 2 3 4]))
assert(S(2)==(0-2.5)/std([1 2 3 4]))
assert(S(3)==(5-2.5)/std([1 2 3 4]))

% Check compatibility with SigmaToPerc
Sos = [1.5 0 -0.3 Inf -Inf];
for iS = 1:length(Sos)
    So = Sos(iS);
    P = SigmaToPerc(So);
    S = PercToSigma(P);
    assert(S==So)
end

end
