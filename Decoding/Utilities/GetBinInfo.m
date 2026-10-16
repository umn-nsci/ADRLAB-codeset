function [Bmin, Bmax, nBin, vt] = GetBinInfo(Xc)
% Get bin information given a bin definition object
%
% INPUT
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
%              V is a tsd along which we are finding the tuning curve
%
% OUTPUT
%   Bmin - min bin value in each stimulus dimension
%   Bmax - max bin value in each stimulus dimension
%   nBin - number of bins in each stimulus dimension
%   vt - cell array of tracking in each dimension
%
% EXAMPLE
%   dims = {{tsd(T, X), 32}, {tsd(T, Y), 32}};
%
% Nov 2017
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

assert(iscell(Xc), 'Input to GetBinInfo must be cell array with bin definitions');
Nd = length(Xc);
Bmin = nan(Nd,1); %fill in the bin info
Bmax = nan(Nd,1);
nBin = nan(Nd,1);
vt = cell(Nd,1);
dBins = 64; %default number of stimulus bins per dimension
for iD = 1:Nd %for each stimulus dimension
    if iscell(Xc{iD})
        if length(Xc{iD})==4 && isa(Xc{iD}{1}, 'tsd') % Xc{i} can be {V, min, max, nbin}
            Bmin(iD) = Xc{iD}{2};
            Bmax(iD) = Xc{iD}{3};
            nBin(iD) = Xc{iD}{4};
        elseif length(Xc{iD})==2 && isa(Xc{iD}{1}, 'tsd') % Xc{i} can be {V, nbin}
            Bmin(iD) = min(Xc{iD}{1}.D(:));
            Bmax(iD) = max(Xc{iD}{1}.D(:));
            nBin(iD) = Xc{iD}{2};
        elseif length(Xc{iD})==1 && isa(Xc{iD}{1}, 'tsd') % Xc{i} can be {V}
            Bmin(iD) = min(Xc{iD}{1}.D(:));
            Bmax(iD) = max(Xc{iD}{1}.D(:));
            nBin(iD) = dBins;
        else
            error(['Unknown bin definition in Xc{' num2str(iD) '}'])
        end
        vt{iD} = Xc{iD}{1};
    elseif isa(Xc{iD}, 'tsd') % Xc{i} can be V
        vt{iD} = Xc{iD};
        Bmin(iD) = min(Xc{iD}.D(:));
        Bmax(iD) = max(Xc{iD}.D(:));
        nBin(iD) = dBins;
    else
        error(['Unknown bin definition in Xc{' num2str(iD) '}'])
    end
end

end
