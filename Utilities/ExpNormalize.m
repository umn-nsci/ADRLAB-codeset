function [L] = ExpNormalize(D)
% Convert a N-by-M matrix from log space to linear, and normalize the 
% result such that each row sums to 1, robust to machine roundoff error.
%
% USAGE
%   L = ExpNormalize(D);
%
% INPUT
%   D - 2D input array.
%
% OUTPUT
%   L - exp(D) normalized such that each row sums to 1. Same size as D.  
%
% Jan 2018
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

D = exp(D-max(D,[],2));
L = D./sum(D,2);

end
