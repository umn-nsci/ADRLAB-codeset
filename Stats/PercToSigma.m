function [S] = PercToSigma(P, varargin)
% Convert a percentile (between 0 and 1) to sigma (standard deviations
% along a normal distribution).  Or, convert data to sigma relative to a
% reference distribution.
%
% USAGE
%   S = PercToSigma(P);
%
%     OR
%
%   S = PercToSigma(D, R);
%
% INPUT if using PercToSigma(P):
%   P - the percentile value (scalar, vector, or matrix - will compute the
%       sigma independently for each element).
%
% INPUT if using PercToSigma(D, R):
%   D - the data.
%       * if scalar, will compute sigma relative to all points in R
%       * if vector with same number of elements as R has columns, will
%           compute sigma for the i-th element of D relative to the i-th 
%           column of R
%       * if vector with same number of elements as R has rows, will
%           compute sigma for the i-th element of D relative to the i-th 
%           rows of R
%       * if vector with different number of elements as R has columns,
%           will compute sigma for each element relative to all points in R
%   R - reference distribution.
%
% OUTPUT
%   S - sigma value for each element in P (same size as P or D)
%
% NOTE:
%   If data is above max element of reference distribution or below min
%   element of reference distribution, computes sigma by computing the
%   standard deviations of the data relative to the reference distribution.
%
% May 2018
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

% Function was called as PercToSigma(D, R)
if ~isempty(varargin)
    D = P;
    R = varargin{1};
    assert(numel(R)>1, 'Reference distribution R must have >1 elements')
    if isscalar(D)
        [~, sinds] = sort([D; R(:)]);
        rank(sinds) = 1:numel(R)+1; 
        Drank = rank(1); %get rank of data w/i distribution
        P = (Drank-1)/numel(R);
        if P==0 || P==1 %data is outside reference distribution
            S = (D-mean(R(:)))/std(R(:));
        else
            S = sqrt(2)*erfinv(2*P-1);
        end
    elseif isvector(D) && length(D)==size(R,2)
        S = nan(size(D)); 
        for iD = 1:length(D) %compute for each column independently
            S(iD) = PercToSigma(D(iD), R(:,iD));
        end
    elseif isvector(D) && length(D)==size(R,1)
        S = nan(size(D)); 
        for iD = 1:length(D) %compute for each row independently
            S(iD) = PercToSigma(D(iD), R(iD,:));
        end
    else %D is vector and length of D ~= number of columns in R
        S = nan(size(D)); 
        for iD = 1:numel(D) %compute for each element of D independently
            S(iD) = PercToSigma(D(iD), R(:));
        end
    end
    
% Function was called as PercToSigma(P)
else
    inrange = P>=0 & P<=1;
    assert(all(inrange(:)), 'Percentiles must be in [0 1]')
    S = sqrt(2)*erfinv(2*P-1);
end

end