function [Z] = QuantileTransform(X, varargin)
% Transform features from a distribution into either a normal or uniform
% distribution, using quantile information.  The transform is applied on
% each feature (column of X) independently.
%
% USAGE
%   QuantileTransform(X, 'OptArgName', OptArgValue)
%
% INPUT
%   X - samples following an arbitrary probability distribution
%
% OPTIONAL INPUTS
%   OutputDistribution - desired output distribution ('normal' or 
%       'uniform', default='normal')
%   KeepReflect - whether or not to keep reflection about a given value,
%       for example, set KeepReflect=0 to ensure that positive values in
%       the input distribution are positive in the output distribution and
%       negative values in the input distribution are negative in the
%       output distribution. (default=false)
%   Resolution - resolution of discretization of the cumulative probability
%       distributions (default = 1000)
%
% OUTPUT
%   Z - the transformed samples
%
% Feb 2018
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

% Process optional arguments
OutputDistribution = 'normal';
KeepReflect = [];
Resolution = 1000;
process_varargin(varargin);

% Check inputs
assert(isempty(KeepReflect) || ...
    isscalar(KeepReflect), ...
    'QuantileTransform: KeepReflect argument must be empty or scalar')
if size(X,1)==1
    X = X(:);
end

% Output array of transformed values
N = size(X,1);
M = size(X,2);
Z = nan(N,M);

% Generate CDF of output distribution
if strcmp(OutputDistribution,'normal') %normal distribution
    ns = sqrt(2)*erfinv(1-1/N); %number of std devs to extend gaussian
    ns = max(3, ns); % but at least extend 3 std devs
    OCDF_X = linspace(-ns,ns,Resolution);
    OCDF_Y = normcdf(OCDF_X);
    OCDF_Y(1) = 0;
    OCDF_Y(end) = 1;
elseif strcmp(OutputDistribution,'uniform') %uniform distribution on [0,1]
    OCDF_X = linspace(0,1,Resolution);
    OCDF_Y = OCDF_X;
else
    error('QuantileTransform: OutputDistribution argument must be ''normal'' or ''uniform''');
end

% Transform each column of X independently
for iC = 1:M
    
    % Generate cumulative distribution function of input
    ICDF_X = sort(X(:,iC));
    ICDF_X = ICDF_X(1:max(1,floor(N/Resolution)):N); %subsample @Resolution
    ICDF_X(1) = min(X(:,iC));
    ICDF_X(end) = max(X(:,iC));
    ICDF_Y = linspace(1/(N+1),1-1/(N+1),length(ICDF_X));
    [ICDF_X, xinds] = unique(ICDF_X);
    ICDF_Y = ICDF_Y(xinds);
    
    % Compute percentiles of each sample
    pc = interp1(ICDF_X, ICDF_Y, X(:,iC));
    
    % Map to output distribution with interpolation
    Z(:,iC) = interp1(OCDF_Y, OCDF_X, pc);
    
    % Keep reflection around a given value
    if isscalar(KeepReflect)
        
        % Find the reflection value in the output
        if KeepReflect<ICDF_X(1)
            inv = min(Z(:,iC));
        elseif KeepReflect>ICDF_X(end)
            inv = max(Z(:,iC));
        else
            ipc = interp1(ICDF_X, ICDF_Y, KeepReflect); %value's percentile
            inv = interp1(OCDF_Y, OCDF_X, ipc);
        end
        
        % Align data to desired value
        Z(:,iC) = Z(:,iC)-inv+KeepReflect;
        
    end

end

end
