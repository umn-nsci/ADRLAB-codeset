function [P] = SigmaToPerc(S)
% Convert sigma values (standard deviations along a normal distribution) to
% percentiles (between 0 and 1).
%
% USAGE
%   P = SigmaToPerc(S);
%
% INPUT
%   S - sigma value(s) (scalar, vector, or matrix - will convert each
%       element independently).
%
% OUTPUT
%   P - percentile value for each element in S (same size as S)
%
% May 2018
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

P = 0.5*(1+erf(S/sqrt(2)));

end