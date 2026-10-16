function test_entropy
% Tests the entropy function
%
% May 2018
% Brendan Hasz
% haszx010@umn.edu

% Check basic functionality
X = [0.5 0.5];
H = entropy(X);
assert(isscalar(H))
assert(H==1)

% Non-normalized data
X = [2 2];
H = entropy(X);
assert(isscalar(H))
assert(H==1)

% Data with nan elements
X = [2 nan 2];
H = entropy(X);
assert(isscalar(H))
assert(H==1)

% Matrix of data
X = [[1 nan 1]' [1/3 1/3 1/3]'];
H = entropy(X);
assert(all(size(H)==[1 2]))
assert(H(1)==1)
assert(abs(H(2)+log2(1/3)) < 1e-15)

% Specify dimension
X = [1 nan 1; 1/3 1/3 1/3];
H = entropy(X, 2);
assert(all(size(H)==[2 1]))
assert(H(1)==1)
assert(abs(H(2)+log2(1/3)) < 1e-15)

end
