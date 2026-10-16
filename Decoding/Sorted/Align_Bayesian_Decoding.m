function B1 = Align_Bayesian_Decoding(B0, z)

% B_out = Align_Bayesian_Decoding(B_in, z)
%  z is a cell array of TSDs to match to
%  1D must be passed in as (B0, {z})

nD = length(z);
nT = length(B0.pxs.time);
assert(nD == length(B0.min));

z_bin = nan(nT,nD);
z_range = arrayfun(@linspace, B0.min, B0.max, B0.nBin, 'UniformOutput', false);
for iD = 1:nD
    [~,~,z_bin(:,iD)] = histcounts(z{iD}.data(B0.pxs.time), z_range{iD});
end
z_shift = floor(-z_bin);
excess_dimensions = repmat({':'},1,nD);
pad = [0 ceil(B0.nBin)];

dB = (B0.max - B0.min)./B0.nBin;
B1.min = -B0.nBin.*dB;
B1.max = 2 * B0.nBin.*dB;
B1.nBin = 3*B0.nBin;
B1.pxs = tsd(B0.pxs.time, nan([nT, B1.nBin]));

for iT = 1:nT
    B0_this = B0.pxs.D(iT,excess_dimensions{:});
    B1_this = padarray(B0_this, pad, nan);
    B1_shift = circshift(B1_this, [0 z_shift(iT,:)]);        
    B1.pxs.D(iT,excess_dimensions{:}) = B1_shift;    
end
