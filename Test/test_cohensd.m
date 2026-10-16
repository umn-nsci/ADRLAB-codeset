function test_cohensd
% Tests the cohensd function
%
% May 2018
% Brendan Hasz
% haszx010@umn.edu

A = randn(1000000,1);
B = 1+randn(1000000,1);
d = cohensd(A, B);
assert(isscalar(d))
assert(abs(d-1)<1.01)

end
