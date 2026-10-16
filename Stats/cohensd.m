function [d] = cohensd(A, B)
% Calculates Cohen's d effect size
%
% USAGE
%   d = cohensd(A, B)
%
% INPUT
%   A - one set of measurements
%   B - another set of measurements
%
% OUTPUT
%   d - Cohen's d effect size between the two sets of measurements
%
% Feb 2018
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

assert(numel(A)>0, 'Input A to cohensd cannot be empty')
assert(numel(B)>0, 'Input B to cohensd cannot be empty')
A = A(:);
B = B(:);
Na = length(A);
Nb = length(B);
s = sqrt( ( (Na-1)*var(A) + (Nb-1)*var(B) ) / (Na + Nb - 2) );
d = abs((mean(A)-mean(B)))/s;

end
