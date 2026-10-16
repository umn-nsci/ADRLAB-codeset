function [Xb, nbins] = StimulusToBinNumber(T, Xc)
% Get the bin number at each timepoint in T from the stimulus and bin
% definitions in Xc.
%
% USAGE
%   Xb = StimulusToBinNumber(T, Xc)
%
% INPUT
%   T - timepoints at which to get bin numbers (Ntimepoints-length vector)
%   Xc - Stimulus values and bin definitions. N-stimulus-dimensions length
%       cell array, each of which can be:
%         Xc{i} can be {V, min, max, nbin}
%         Xc{i} can be {V, nbin}
%         Xc{i} can be {V}
%         Xc{i} can be V
%            where
%              min = minimum along that dimension 
%                 (defaults to minimum value on that dimension)
%              max = maximum along that dimension
%                 (defaults to maximum value on that dimension)
%              nBins = number of bins along that dimension (defaults to 64)
%              V is a tsd of stimulus in that dimension
%
% OUTPUT
%   Xb - Bin number/index at each timepoint.  Ntimepoints-length vector.
%   nbins - total number of bins (index of last bin)
%
% May 2018
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

% Check inputs
assert(isvector(T), 'T must be a vector of timepoints')
assert(iscell(Xc), 'Xc must be a cell array of stimulus bin definitions')
for iD = 1:length(Xc)
    assert(isa(Xc{iD}, 'tsd') || isa(Xc{iD}{1}, 'tsd'), ...
        'First element of each Xc must be a tsd object with stimulus values')
end
    
% Dimensions
Nt = length(T);  %number of timepoints
Nd = length(Xc); %number of stimulus dimensions

% Get bin definitions and tracking
[Bmin, Bmax, Nbin, vt] = GetBinInfo(Xc);
nbins = prod(Nbin); %total number of bins

% Compute bin edges in each dimension
E = cell(Nd, 1);
for iD = 1:Nd
    E{iD} = linspace(Bmin(iD), Bmax(iD), Nbin(iD)+1);
end

% Extract stimulus in each dimension (interpolate!)
X = nan(Nt, Nd);
for iD = 1:Nd
    vtd = vt{iD}.data;
    vtt = vt{iD}.range;
    valid = ~isnan(vtd) & ~isnan(vtt);
    X(:,iD) = interp1(vtt(valid), vtd(valid), T);
end

% Compute bin for each sample
Xb = nan(Nt, 1);
for iT = 1:Nt
    tbin = find(histcn(X(iT,:), E{:}), 1);
    if isempty(tbin) %outside of bins or X(iT,:) was nan
        Xb(iT) = nan;
    else
        Xb(iT) = tbin;
    end
end
% TODO: there's *gotta* be a faster way to do this...

% Reject bins which are invalid
Xb(Xb>nbins | Xb<1) = nan;

end
