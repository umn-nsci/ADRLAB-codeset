function [lfpFp, cellNames] = Pull_ROI_LFPs(sd, ROI)
% Returns lfp absolute filepaths and probe names of csc recordings from ROI.  
% ROI must match target on ExpKeys.SiProbe.Target
%
% CMG 12/05/2024


target = sd.ExpKeys.SiProbe.Target;

idx = ismember(target, ROI);
if ~any(idx)
    fprintf('%s does not have target region\n', sd.ExpKeys.SSN);
    lfpFp = []; cellNames = [];
    return;
end

port = sd.ExpKeys.SiProbe.IntanPort{idx};
iChannels = ['Si', port];
allLfps = FindFiles('*.lfp', 'StartingDirectory', sd.ExpKeys.fd, 'CheckSubdirs', 0);
lfpFp = allLfps(contains(allLfps, iChannels));
[~, cellNames] = cellfun(@fileparts, lfpFp, 'UniformOutput', false);