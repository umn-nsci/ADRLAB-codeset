function WriteWaveFormsFromTfile_Nlynx(fc, varargin)

% WriteWaveFormsFromTfile_Nlynx(fc, varargin)
% fc = list of .t or ._t files to use
% assumes that there is a corresponding set of .ncs Pxx files with available
%
% note - builds the array of waveforms and fills it by loading each P file
% sequentially for memory purposes.

samplingWindow = -16:48;
channelMap = [];
process_varargin(varargin);

nSamps = length(samplingWindow); % number of samples at whatever sampling rate is being pulled in
wMin = min(samplingWindow);
wMax = max(samplingWindow);

% load .t and ._t files
S = LoadSpikes(fc);
nC = length(S);

% assumes all fc are from the same directory
fd = cellfun(@fileparts, fc, 'UniformOutput', false);
[~,SSN] = fileparts(fd{1});
assert(all(cellfun(@strcmp, fd, repmat(fd(1), [nC,1]))));

% find the P files
Pfc = FindFiles(sprintf('%s-P*.ncs', SSN));
nCh = length(Pfc);

% build empty arrays
wv = cell(nC,1);
for iC = 1:nC
    wv{iC} = nan(length(S{iC}.data), nCh, nSamps);
end

% TODO REODER BY CHANNEL MAP
if ~isempty(channelMap)
    disp(['Using channel map ', channelMap]);
    [~, ~, sensor, ~, ~, ~, ycoords, ~, ~] = GetChannelMap_kilosort(channelMap);
    [~,order] = sort(sensor * 1000 + ycoords);
    Pfc = Pfc(order);
end


% for each Pfc file
for iCh = 1:nCh
    h = waitbar(iCh/nCh);
    csc = LoadCSC(Pfc{iCh});
    iX = 1:length(csc.T);
    
    for iC = 1:nC % for each cell fill in this channel
        ixT = interp1(csc.T, iX, S{iC}.data, 'nearest');
        k = ixT > wMin & ixT < (length(csc.T)-wMax);
        wv0 = csc.D(ixT(k)+samplingWindow);
        wv{iC}(k,iCh,:) = reshape(wv0, [sum(k), nSamps]);
    end
end
    
delete(h);

fs = 1./csc.dt;
xrange = nan(nSamps, nCh);
for iCh = 1:nCh
    xrange(:,iCh) = ((iCh * 1.5* nSamps) + samplingWindow) * fs;
end

% write average wv files
for iC = 1:nC    
    [fd,fn,~] = fileparts(fc{iC});
    wvfn = fullfile(fd, [fn '-wv.mat']);
    mWV = squeeze(nanmean(wv{iC},1))';
    sWV = squeeze(nanstd(wv{iC},1,1))'/sqrt(length(S{iC}.data));
    save(wvfn, 'xrange', 'mWV', 'sWV');
end

