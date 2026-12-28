function [S, cellNames, idx] = Pull_ROI_Spikes(sd, ROI, options)
% Returns spike ts data and cell names of cells recorded from ROI. 
% ROI must match target on ExpKeys.SiProbe.Target.
%
% CMG 12/05/2024

arguments
    sd (1,1) struct;    
    ROI (1,1) string;
    options.portfield = 'IntanPort';
end

if ~isfield(sd, 'S')
    fprintf('%s does not have spike data\n', sd.ExpKeys.SSN);
    S = [];
    cellNames = [];
    return;
end

target = string(sd.ExpKeys.SiProbe.Target);

idx = ismember(target, ROI);
if ~any(idx)
    fprintf('%s does not have target region\n', sd.ExpKeys.SSN);
    S = [];
    cellNames = [];
   return;
end

port = sd.ExpKeys.SiProbe.(options.portfield){idx};
iChannels = (['Si', port]);
idx = contains(sd.fc, iChannels);

cellNames = sd.fn(idx);
S = sd.S(idx);
end