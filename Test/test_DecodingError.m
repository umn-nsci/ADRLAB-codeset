function test_DecodingError
% Tests the DecodingError function.
%
% May 2018
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

% 1D Max
vt = tsd([1 2 3 4 5], [1 1 1 2 3]');
B.min = 1;
B.max = 3;
B.nBin = 3;
B.pxs = tsd([1 2 3 4 5], [1 0 0;
                          0 1 0;
                          0 0 1;
                          0 0 1;
                          0 0 1]);
E = DecodingError(vt, B, 'Type', 'max');
assert(length(E.T)==5)
assert(length(E.T)==length(E.D))
assert(all(E.T==B.pxs.T))
assert(E.D(1)==0)
assert(E.D(2)==1)
assert(E.D(3)==2)
assert(E.D(4)==1)
assert(E.D(5)==0)

% 1D Weighted
vt = tsd([1 2 3 4 5], [1 1 1 2 3]');
B.min = 1;
B.max = 3;
B.nBin = 3;
B.pxs = tsd([1 2 3 4 5], [0.5 0.5 0;
                          2/3 0 1/3;
                          0 1/3 2/3;
                          0.5 0 0.5;
                          0 0 1]);
E = DecodingError(vt, B);
assert(length(E.T)==5)
assert(length(E.T)==length(E.D))
assert(all(E.T==B.pxs.T))
assert(E.D(1)==0.5)
assert(E.D(2)==2/3)
assert(abs(E.D(3)-5/3)<1e-15)
assert(E.D(4)==1)
assert(E.D(5)==0)

% 2D Max
vt = tsd([1 2 3 4], [1 1;
                     2 2;
                     2 2;
                     2 2]);
B.min = [1 1];
B.max = [2 2];
B.nBin = [2 2];
pxs(1,:,:) = [1 0; 0 0];
pxs(2,:,:) = [1 0; 0 0];
pxs(3,:,:) = [0 1; 0 0];
pxs(4,:,:) = [0 0; 0 1];
B.pxs = tsd([1 2 3 4], pxs);
E = DecodingError(vt, B, 'Type', 'max');
assert(length(E.T)==4)
assert(length(E.T)==length(E.D))
assert(all(E.T==B.pxs.T))
assert(E.D(1)==0)
assert(E.D(2)==sqrt(2))
assert(E.D(3)==1)
assert(E.D(4)==0)

% 2D Weighted
vt = tsd([1 2 3 4], [1 1;
                     2 2;
                     2 2;
                     2 2]);
B.min = [1 1];
B.max = [2 2];
B.nBin = [2 2];
pxs(1,:,:) = [0.5 0; 0.3 0.2];
pxs(2,:,:) = [0.6 0.4; 0 0];
pxs(3,:,:) = [0 1; 0 0];
pxs(4,:,:) = [0 0; 0 1];
B.pxs = tsd([1 2 3 4], pxs);
E = DecodingError(vt, B);
assert(length(E.T)==4)
assert(length(E.T)==length(E.D))
assert(all(E.T==B.pxs.T))
assert(E.D(1)==0.2*sqrt(2)+0.3*1)
assert(E.D(2)==0.6*sqrt(2)+0.4*1)
assert(E.D(3)==1)
assert(E.D(4)==0)

end