function test_dist
% Tests the dist function
%
% May 2018
% Brendan Hasz
% haszx010@umn.edu

% 1D
A = [0 1 2 2 2]';
B = [0 0 0 1 2]';
D = dist(A, B);
assert(all(D==[0 1 2 1 0]'))

% 2D
A = [1 1;
     1 2; 
     2 2;
     2 2; 
     2 2];
B = [1 1;
     1 1;
     1 1;
     2 1;
     2 2];
D = dist(A, B);
assert(all(D==[0 1 sqrt(2) 1 0]'))

% 3D
A = [1 1 1;
     1 2 1; 
     2 2 1;
     2 2 2;
     2 2 2;
     2 2 2;
     2 2 2];
B = [1 1 1;
     1 1 1;
     1 1 1;
     1 1 1;
     1 2 1; 
     2 2 1;
     2 2 2];
D = dist(A, B);
assert(all(D==[0 1 sqrt(2) sqrt(3) sqrt(2) 1 0]'))

end
