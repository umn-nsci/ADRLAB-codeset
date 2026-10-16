function [times, waveforms] = LoadSpikeWaveforms_Intan(sensor_path, ignored_sorted_paths)
    % Call the function in the ADRLAB codeset
    % which is maintained by Brendan
    [times, waveforms] = LoadIntanSpikes(sensor_path);