function test_meshgridn
% Tests the meshgridn function
%
% Nov 2017
% Brendan Hasz
% haszx010@umn.edu

% Dummy data
A = 1:3;
B = 2:3:11;

% Matlab's version
[Ao, Bo] = ndgrid(A, B);

% meshgridn
C = meshgridn({A, B});

% Ensure they're the same
Ao = Ao';
Bo = Bo';
assert(all(all(C==[Ao(:) Bo(:)])))

end
