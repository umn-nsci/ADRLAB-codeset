function RemoveClusterNoise(fpath, varargin)
sensor = 'Si';
ChannelMapSuffix = '';
KilosortVersion = 1;
process_varargin(varargin);

if KilosortVersion == 1
    KSfldrBaseName = 'KilsortOriginal';
elseif KilosortVersion == 2
    KSfldrBaseName = 'KilosortV2Original';
else
    error('Something is wrong, KS above V2 is not supported');
end

KSOriginalDir = sprintf('%s-%s', KSfldrBaseName, sensor);
if ~isempty(ChannelMapSuffix)
    KSOriginalDir = sprintf('%s-%s_%c', KSfldrBaseName, sensor, ChannelMapSuffix);
end
fpath_KS0 = fullfile(fpath, KSOriginalDir); %save the non autoclustered
if ~exist(fpath_KS0, 'dir')
    mkdir(fpath_KS0);
end
PhyAutoClustering(fpath, fpath_KS0);
end