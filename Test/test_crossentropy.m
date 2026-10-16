function test_crossentropy
% Tests the crossentropy function
%
% May 2018
% Brendan Hasz
% haszx010@umn.edu

% Check basic functionality
P = [0.5 0.5];
Q = [0.5 0.5];
H = crossentropy(P, Q);
assert(isscalar(H))
assert(H==1)

% Non-normalized data
P = [1 2];
Q = [2 1];
H = crossentropy(P, Q);
assert(isscalar(H))
assert(H==-(2/3)*log2(1/3)-(1/3)*log2(2/3))

% Data with nan elements
P = [2 nan 2];
Q = [2 nan 2];
H = crossentropy(P, Q);
assert(isscalar(H))
assert(H==1)

% Matrix of data
P = [[1 nan 1]' [1/3 1/3 1/3]'];
Q = [[2 nan 2]' [0 1/3 0]'];
H = crossentropy(P, Q);
assert(all(size(H)==[1 2]))
assert(H(1)==1)
assert(H(2)==0)

% Specify dimension
P = [1 nan 1; 1/3 1/3 1/3];
Q = [2 nan 2; 0 1/3 0];
H = crossentropy(P, Q, 2);
assert(all(size(H)==[2 1]))
assert(H(1)==1)
assert(H(2)==0)

end
