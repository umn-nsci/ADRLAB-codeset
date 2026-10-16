function [SDkl] = SymKLD(varargin)
% Compute the symmetrised Kullback-Leibler Divergence between two 
% distributions.
%
% USAGE
%   SDkl = SymKLD(x, P, Q)
%
% INPUT
%   x - x values of probability distribution samples (vector)
%   P - Probability values of one probability distribution (x-len vector)
%   Q - Probability values of another prob distribution (x-len vector)
%
% OUTPUT
%   SDkl - the symmetrised Kullback-Leibler divergence between P and Q
%
% Feb 2018
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

% Discrete Kullback–Leibler divergence
if length(varargin)==2
    P = varargin{1};
    Q = varargin{2};
    SDkl = KLD(P, Q) + KLD(Q, P);
    
% Continuous Kullback–Leibler divergence
elseif length(varargin)==3
    x = varargin{1};
    P = varargin{2};
    Q = varargin{3};
    SDkl = KLD(x, P, Q) + KLD(x, Q, P);

% Unknown number of inputs
else
    error('SymKLD takes either 2 (P,Q) or 3 (x,P,Q) arguments')
    
end

end