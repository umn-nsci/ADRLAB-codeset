function [Dkl] = KLD(varargin)
% Compute the Kullback-Leibler Divergence between two distributions.
% Handles both discrete and continuous cases.
%
% USAGE for discrete probability distributions
%   Dkl = KLD(P, Q)
%
% USAGE for continuous probability distributions
%   Dkl = KLD(x, P, Q)
%
% INPUT
%   x - x values of probability distribution samples (vector)
%   P - Probability values of 1st probability distribution (x-len vector)
%   Q - Probability values of 2nd probability distribution (x-len vector)
%
% OUTPUT
%   Dkl - the Kullback-Leibler divergence between P and Q ( Dkl(P||Q) )
%
% Feb 2018
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

% Discrete Kullback–Leibler divergence
if length(varargin)==2
    P = varargin{1};
    Q = varargin{2};
    assert(nnz(P<0)==0, 'Input P to KLD cannot have negative values')
    assert(nnz(Q<0)==0, 'Input Q to KLD cannot have negative values')
    assert(numel(P)==numel(Q), 'Inputs P and Q to KLD must be same size')
    P = P(:);
    Q = Q(:);
    ig = P.*log(P./Q);
    ig(P==0 | Q==0) = 0; %define log(0)=0
    Dkl = sum(ig);
    
% Continuous Kullback–Leibler divergence
elseif length(varargin)==3
    x = varargin{1};
    P = varargin{2};
    Q = varargin{3};
    assert(nnz(P<0)==0, 'Input P to KLD cannot have negative values')
    assert(nnz(Q<0)==0, 'Input Q to KLD cannot have negative values')
    assert(numel(x)==numel(P) && numel(P)==numel(Q), ...
        'Inputs x, P, and Q to KLD must be same size')
    x = x(:);
    P = P(:);
    Q = Q(:);
    ig = P.*log(P./Q);
    ig(P==0 | Q==0) = 0; %define log(0)=0
    Dkl = trapz(x, ig);
    
% Unknown number of inputs
else
    error('KLD takes either 2 (P,Q) or 3 (x,P,Q) arguments')
    
end
    
end