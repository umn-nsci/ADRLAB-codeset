function [Hpq] = crossentropy(P, Q, varargin)
% Compute the cross entropy between two discrete probability distributions.
% Will normalize if elements in P or Q do not sum to 1
%
% USAGE
%   Hpq = crossentropy(P, Q)
% 
%    OR
%
%   Hpq = crossentropy(P, Q, dim)
%
% INPUT
%   P - Probability values of a probability distribution (the "true"
%       distribution, a vector or a matrix)
%   Q - Probability values of a 2nd probability distribution (the 
%       "unnatural" probability distribution, must be same size as P)
%   dim - dimension across which to compute cross entropy
%
% OUTPUT
%   Hpq - cross entropy (in bits) between P and Q
%
% Feb 2018
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

% Check inputs
assert(nnz(P<0)==0, 'Input P to crossentropy cannot have negative values')
assert(nnz(Q<0)==0, 'Input Q to crossentropy cannot have negative values')
assert(all(size(P)==size(Q)), 'Inputs P and Q to crossentropy must be same size')

% Optional 2nd arg is dimension across which to operate
if ~isempty(varargin) && isscalar(varargin{1}) && mod(varargin{1},1)==0
    dim = varargin{1};
elseif isvector(P) && size(P,2)>1 %horizontal vector
    dim = 2;
else
    dim = 1;
end

% Define log(0)=0
Q(Q==0) = nan;

% Normalize
P = P./nansum(P, dim);
Q = Q./nansum(Q, dim);

% Calculate cross entropy
Hpq = -nansum(P.*log2(Q), dim); 

end