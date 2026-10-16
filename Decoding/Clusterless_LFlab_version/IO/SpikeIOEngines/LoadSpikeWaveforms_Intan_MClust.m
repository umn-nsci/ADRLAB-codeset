function [times, waveforms, cell_ids] = LoadSpikeWaveforms_Intan_MClust(sensor_path, sorted_paths)
    % Call the function in the ADRLAB codeset
    % which is maintained by Brendan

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
    sorted_times = sorted_times/10000;

    [times, waveforms] = LoadIntanSpikes(sensor_path, sorted_times, 1);