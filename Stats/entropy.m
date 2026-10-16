function [H] = entropy(X, varargin)
% Calculates the entropy in bits of a discrete probability distribution
% Will normalize if elements in X do not sum to 1.  Ignores NaN elements.
%
% USAGE
%   H = entropy(X)
%
%     OR
%
%   H = entropy(X, dim)
%
% INPUT
%   X - vector or matrix of values
%   dim - dimension across which to compute entropy (default = 1)
%
% OUTPUT
%   H - Shannon entropy of distribution in X.
%
% Nov 2017
% Brendan Hasz
% haszx010@umn.edu

% Check input
assert(nnz(X<0)==0, 'Input to entropy cannot have negative values')

% Optional 2nd arg is dimension across which to operate
if ~isempty(varargin) && isscalar(varargin{1}) && mod(varargin{1},1)==0
    dim = varargin{1};
elseif isvector(X) && size(X,2)>1 %horizontal vector
    dim = 2;
else
    dim = 1;
end

% Define log(0)=0
X(X==0) = nan;

% Compute entropy along requested dimension
X = X./nansum(X, dim); %normalize
H = -nansum(X.*log2(X), dim); %calculate entropy

end
