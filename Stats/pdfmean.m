function [mu] = pdfmean(X, P)
% Compute the mean of a distribution given the probability density function
%
% USAGE
%   mu = pdfmean(X, P)
%
% INPUT
%   X - X values of probability distribution samples (vector, or matrix of
%       same size as P, or a cell array of same size as P).
%   P - probability values of distribution at X (vector or matrix of same
%       size as X, or matrix with same number of rows as elements in X, or
%       cell array of same size as X).
%
% OUTPUT
%   mu - the mean of the distribution(s) defined by X and P.  If P was a
%       vector, mu is a scalar.  If P was a matrix, mu is a vector with the
%       same number of elements as columns in P.  If P was a cell array, mu
%       is a cell array of the same length as P.
%
% NOTE
%   If f(X)=P is not a probability distribution (i.e. the integral of f(X)
%       does not sum to 1), it will be normalized such that the integral of
%       f(X)=P sums to 1.
%
% Feb 2018
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

% Both X and P are cell arrays
if iscell(X) && iscell(P)
    assert(length(X)==length(P), ...
        'X and P must have same size if they are cell arrays')
    mu = cell(length(P),1);
    for iC = 1:length(P)
        mu{iC} = pdfmean(X{iC}, P{iC});
    end

% Both X and P are vectors
elseif isvector(X) && isvector(P) && numel(X)==numel(P)
    P = P/trapz(X, P); %normalize f(x)=p
    mu = trapz(X, X(:).*P(:)); %compute the mean
    
% X is vector but P is matrix
elseif isvector(X) && size(P,1)==numel(X) 
    mu = nan(size(P,2),1);
    for iC = 1:size(P,2) %for each column of p,
        mu(iC) = pdfmean(X, P(:,iC)); %compute mean
    end
    
% Both X and P are matrixes
elseif all(size(X)==size(P)) 
    mu = nan(size(P,2),1);
    for iC = 1:size(P,2) %for each column of p,
        mu(iC) = pdfmean(X(:,iC), P(:,iC)); %compute mean w/ this col of x
    end
    
% Unknown X and P
else
    error('Either X and P be the same size, or length of X must be same as 1st dimension of P');
    
end

end