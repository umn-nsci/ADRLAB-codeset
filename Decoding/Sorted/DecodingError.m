function [E] = DecodingError(vt, B, varargin)
% Compute the decoding error.
%
% USAGE
%   [E] = DecodingError(vt, B, 'OptArgName', OptArgValue);
%
% INPUT
%   vt - video tracking tsd.  vt.D should be Ntimepoints-by-Ndimensions.
%   B - decoding structure as output by BayesianDecoding
%
% OPTIONAL INPUTS
%   Type - type of decoding error.  Options are:
%       'weighted' : compute the error as distance to bins, weighted by
%           each bin's posterior likelihood (default)
%       'max' : compute the error as the distance to the bin with the
%           highest posterior
%
% OUTPUT
%   E - the decoding error
%
% May 2018
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

% GWD June 2020 - NaNed out error bins with no tracking data

% Optional arguments
Type = 'weighted';
process_varargin(varargin);

% Compute positions of each bin
if length(B.min)==1 %1 dimension
    P = linspace(B.min(1), B.max(1), B.nBin(1))';
elseif length(B.min)==2 %2 dimensions
    [Px, Py] = meshgrid(linspace(B.min(1), B.max(1), B.nBin(1)), ...
                    linspace(B.min(2), B.max(2), B.nBin(2)));
    Px = Px'; 
    Py = Py';
    P = [Px(:), Py(:)];
elseif length(B.min)==3 %3 dimensions
    [Px, Py, Pz] = meshgrid(linspace(B.min(1), B.max(1), B.nBin(1)), ...
                    linspace(B.min(2), B.max(2), B.nBin(2)), ...
                    linspace(B.min(3), B.max(3), B.nBin(3)));
    Px = Px'; 
    Py = Py';
    Pz = Pz';
    P = [Px(:), Py(:), Pz(:)];
else 
    error('Only up to 3 dimensions are supported');
end
    
% Weighted error
if strcmp(Type, 'weighted') 
    D = nan(size(B.pxs.D,1), size(P, 1));
    for iB = 1:size(P, 1) %distance from each bin to each tracking point
        D(:,iB) = sqrt(sum(power(P(iB,:)-vt.data(B.pxs.range), 2), 2));
    end
    E = nansum(D.*B.pxs.D(:,:), 2);    
   

% Get error from max likelihood location to true location
elseif strcmp(Type, 'max') 
    [~, minds] = max(B.pxs.D(:,:), [], 2); %most prob bin for each timestep
    E = sqrt(sum(power(P(minds,:)-vt.data(B.pxs.range), 2), 2)); %error
else
    error('Only ''weighted'' and ''max'' error Types are supported')
end

% NaNout error from bins where there was no tracking data to begin wtih
noTracking = any(isnan(vt.data(B.pxs.range)),2);
E(noTracking) = nan;


% Make a tsd
E = tsd(B.pxs.range, E);

end
