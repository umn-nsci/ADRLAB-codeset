function [times, waveforms] = LoadSpikeWaveforms_Neuralynx(sensor_path, ignored_sorted_paths)
	% Read all timestamps and spike waveforms from .ntt file
	[raw_times, raw_waves] = LoadTT_NeuralynxNT_asInts(sensor_path);

	% Convert times from ints and return
	times = raw_times / 10000;
	waveforms = raw_waves;