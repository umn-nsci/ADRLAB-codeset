function [S, cellNames] = Pull_ROI_Spikes(sd, ROI)
% Returns spike ts data and cell names of cells recorded from ROI. 
% ROI must match target on ExpKeys.SiProbe.Target.
%
% CMG 12/05/2024


if ~isfield(sd, 'S')
    fprintf('%s does not have spike data\n', sd.ExpKeys.SSN);
    S = [];
    cellNames = [];
    return;
end

target = sd.ExpKeys.SiProbe.Target;

idx = ismember(target, ROI);
if ~any(idx)
    fprintf('%s does not have target region\n', sd.ExpKeys.SSN);
    S = [];
    cellNames = [];
   return;
end

port = sd.ExpKeys.SiProbe.IntanPort{idx};
iChannels = (['Si', port]);
idx = contains(sd.fc, iChannels);

cellNames = sd.fn(idx);
S = sd.S(idx);
