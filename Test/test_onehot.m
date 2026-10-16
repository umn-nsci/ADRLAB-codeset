function test_onehot
% Tests the onehot function
%
% May 2018
% Brendan Hasz
% haszx010@umn.edu

% Single categorical variable
C = [1 1 2 3 1];
H = onehot(C);
assert(size(H,2)==3)
assert(size(H,1)==5)
assert(all(H(1,:)==[1 0 0]))
assert(all(H(2,:)==[1 0 0]))
assert(all(H(3,:)==[0 1 0]))
assert(all(H(4,:)==[0 0 1]))
assert(all(H(5,:)==[1 0 0]))

% Multiple categorical variables
C = [[1 1 2 3 1]' [4 5 6 7 8]'];
H = onehot(C);
assert(size(H,2)==8)
assert(size(H,1)==5)
assert(all(H(1,1:3)==[1 0 0]))
assert(all(H(2,1:3)==[1 0 0]))
assert(all(H(3,1:3)==[0 1 0]))
assert(all(H(4,1:3)==[0 0 1]))
assert(all(H(5,1:3)==[1 0 0]))
assert(all(H(1,4:8)==[1 0 0 0 0]))
assert(all(H(2,4:8)==[0 1 0 0 0]))
assert(all(H(3,4:8)==[0 0 1 0 0]))
assert(all(H(4,4:8)==[0 0 0 1 0]))
assert(all(H(5,4:8)==[0 0 0 0 1]))

end
