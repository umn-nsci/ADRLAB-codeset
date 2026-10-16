function [D] = dist(A, B)
% Compute the euclidian distance between two sets of points
%
% USAGE
%   D = dist(A, B);
%
% INPUT
%   A - a set of points.  Npoints-by-Ndimensions matrix.
%   B - another set of points.  Npoints-by-Ndimensions matrix.
%
% OUTPUT
%   D - distance between points in A and B.  Npoints-length vector.
%
% Apr 2018
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

D = sqrt(sum(power(A-B,2),2));

end
