function [ D ] = NykampDistance( z, L0, L1, varargin)
% [ D ] = NykampDistance( z, L0, L1, varargin)
% z = tsd of nT x nD (e.g. [x y] or Q matrix)
% will restrict z to each lap, resample to nSampsPerLap and calculate the
% euclidean distance

nSampsPerLap = 1000;
varargin = process_varargin(varargin);

% check
assert(length(L0)==length(L1), 'lap ID mismatch');
assert(all(isnan(L1) | isnan(L0) | L1>L0), 'lapend < lapstart');

% go
nLaps = length(L0);
nD = size(z.data,2);

% generate zL matrix
zL = nan(nLaps, nSampsPerLap, nD);
nonNAN = false(nLaps,1);
for iL = 1:nLaps
    if ~isnan(L0(iL)) && ~isnan(L1(iL))
        z0 = z.restrict(L0(iL), L1(iL));
        zD = z0.data;
        
        if (~isempty(zD)) && (size(zD,1)>1) && (~all(isnan(zD(:))))
            zL(iL,:,:) = interp1(z0.range, z0.data, ...
                linspace(L0(iL), L1(iL), nSampsPerLap), 'linear', 'extrap');
            nonNAN(iL) = true;
        end
    end
end

% calculate D
D = nan(nLaps);
for iL = 1:nLaps
    D(iL,iL) = 0;
    for jL = (iL+1):nLaps
        if nonNAN(iL) && nonNAN(jL)
            d0 = (zL(iL,:,:) - zL(jL,:,:)).^2;
            d0 = sqrt(mean(sum(d0,3),2))/nD;
            d0 = squeeze(d0);
            D(iL, jL) = d0;
            D(jL, iL) = D(iL, jL);
        end
    end
end


