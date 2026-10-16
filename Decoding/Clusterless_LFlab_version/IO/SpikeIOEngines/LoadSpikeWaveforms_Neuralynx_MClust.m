function [times, waveforms, cell_ids] = LoadSpikeWaveforms_Neuralynx_MClust(raw_path, sorted_paths)
% Builds an array of spike times and waveforms from a .ntt, only keeping
% spike times listed in a .t file
%
%   raw_path:     The path of a .ntt file containing all timestamps and
%                       raw waveforms from a single sensor
%   sorted_paths: A cell array of .t files containing timestamps of sorted
%                       spikes
% 
% Returns an array of index-matched sorted times and waveforms

% Skip sensors without spike sorting
if numel(sorted_paths) == 0
    times = []; waveforms = []; cell_ids = [];
    return
end

% Threshold for timestamp matching
threshold = 1;

% Read all timestamps and spike waveforms from .ntt file
[raw_times, raw_waves] = LoadTT_NeuralynxNT_asInts(raw_path);

% Read timestamps from the .t files and collapse into a single, sorted array 
sorted_times_cell = LoadSpikeTimesAsInts_MClust(sorted_paths);
sorted_times = [];
cell_ids = [];
for i = 1:numel(sorted_times_cell)
    cell_spike_times = sorted_times_cell{i};
    sorted_times = [sorted_times; cell_spike_times];
    cell_ids = [cell_ids; repmat(CellIDFromFilename(sorted_paths{i}), numel(cell_spike_times), 1)];
end
[sorted_times, sort_idxs] = sort(sorted_times);
cell_ids = cell_ids(sort_idxs);


% Allocate memory for waveforms to keep
waves = zeros(length(sorted_times), size(raw_waves, 2), size(raw_waves, 3));

iR = 1;  % Index for the raw spike times
iS = 1;  % Index for the sorted spike times
nS = 1;  % Will hold the new index of each spike and final count in test set

% For every spike time
while (iR <= numel(raw_times) && iS <= numel(sorted_times))

    % The raw spike time is near the current sorted spike time
    if abs(raw_times(iR) - sorted_times(iS)) <= threshold
        waves(nS,:,:) = raw_waves(iR,:,:);
        nS = nS + 1;
        iS = iS + 1;

    % The raw spike time is past the current sorted spike time
    elseif sorted_times(iS) < raw_times(iR) - threshold
        iS = iS + 1;

    % The raw spike time is before the current sorted spike time
    else % raw_times(iR) < sorted_times(iS) - threshold
        iR = iR + 1;
    end
end

times = sorted_times / 10000;
waveforms = waves;

end