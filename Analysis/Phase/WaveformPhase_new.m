function [ phase, cycle_times ] = WaveformPhase_new( signal_times, signal_data )
% Calculate the phase of a waveform within a range of frequencies given a
% raw (unfiltered) signal. Applies a broad bandpass filter then finds the
% local peaks (or minima) then limits to peaks separated by the frequency
% of interest. The phase is calculated such that there is an equal number
% of degrees from the start of a cycle to the midpoint and the midpoint to
% the end of the cycle. The midpoint is defined by the minimum (or maximum)
% of the signal within the cycle so the phase is unaffected by temporal
% asymmetries.

    %% Default Settings
    
    % Specifications for the signal preprocessing bandpass filter
    Prepass_low = 1;        % Hz
    Prepass_high = 80;      % Hz
    Prepass_order = 256;
    
    % Specifications for the waveform of interest
    Waveform_low = 6;       % Hz
    Waveform_high = 10;     % Hz
    
    % The range to use for phase interpolation
    AscendingRange = [0, 180];
    DescendingRange = [180, 360];
    
    % Interpolation method passed through to interp1
    InterpolationMethod = 'linear';
   
    % 0 -> Peak to peak waveform phase
    % 1 -> Trough to trough waveform phase
    PeakTroughMode = 1;
    
    %% Filter, find cycle times, interpolate phase
    
    % Broadband filter the signal
    sample_rate =  1.0 / nanmedian(diff(signal_times));
    prepass_filter = fir1(Prepass_order, [Prepass_low / (sample_rate/2); Prepass_high / (sample_rate / 2)], 'bandpass'); 
    filt_signal = filtfilt(prepass_filter, 1, signal_data);
    
    % Get the maximum and minimum periods of the waveform band of interest
    % in number of samples
    min_period_samples = floor(sample_rate / Waveform_high);
    max_period_samples = ceil(sample_rate / Waveform_low);
    
    transform = 0;
    if PeakTroughMode
        % Flip the signal (but ensure it's greater than zero for findpeaks
        transform =  1.01 * nanmax(filt_signal);
        filt_signal = transform - filt_signal;
    end
    
    % Get the local peaks in the signal
    [~, cycle_peak_idxs] = findpeaks(filt_signal, 'MinPeakDistance', min_period_samples);
    % Matlab R2017b alternative function
    % cycle_peak_mask = islocalmax(filt_signal, 'FlatSelection', 'first', 'MinSeparation', min_period_samples);

 
    % Get all cycles within the period length of interest
    cycle_period_samples = [diff(cycle_peak_idxs); numel(cycle_peak_idxs) - cycle_peak_idxs(end)];
    cycle_mask = and(cycle_period_samples < max_period_samples, cycle_period_samples > min_period_samples);
    cycle_start_idxs = cycle_peak_idxs(cycle_mask);
    
    % Get the local minimum and endpoint for each cycle
    % can't just loop through cycle_start_idxs because dropped cycles will
    % increase apparent cycle length and we just want midpoint of
    % peak->next peak not cycle->cycle
    cycle_midpoint_idxs = zeros(numel(cycle_start_idxs), 1);
    cycle_end_idxs = zeros(numel(cycle_start_idxs), 1);
    cycle_id = 1;
    for i = 1:numel(cycle_peak_idxs) - 1
        if ~(cycle_mask(i)), continue; end
        cycle_idxs = cycle_peak_idxs(i):cycle_peak_idxs(i + 1);
        [~, idx] = min(filt_signal(cycle_idxs));
        cycle_midpoint_idxs(cycle_id) = cycle_peak_idxs(i) + idx - 1;
        cycle_end_idxs(cycle_id) = cycle_peak_idxs(i + 1);
        cycle_id = cycle_id + 1;
    end
    
    % Get time values
    cycle_start_times = signal_times(cycle_start_idxs);
    cycle_midpoint_times = signal_times(cycle_midpoint_idxs);
    cycle_end_times = signal_times(cycle_end_idxs);
    
    % Interpolate between times to get the phase
    phase = NaN(numel(signal_times), 1);
    for i = 1:numel(cycle_start_idxs)
        ascending_idxs = cycle_start_idxs(i):cycle_midpoint_idxs(i);
        descending_idxs = cycle_midpoint_idxs(i):cycle_end_idxs(i);
        
        % Interpolate using times rather than idxs in case of fluctuations
        % in the sample rate
        phase(ascending_idxs) = interp1([cycle_start_times(i), cycle_midpoint_times(i)], AscendingRange, signal_times(ascending_idxs), InterpolationMethod);
        phase(descending_idxs) = interp1([cycle_midpoint_times(i), cycle_end_times(i)], DescendingRange, signal_times(descending_idxs), InterpolationMethod);
    end
    
    % Restore the signal? for debugging
    % filt_signal = transform - filt_signal;
    
    % Return a times tuple
    cycle_times = [cycle_start_times, cycle_midpoint_times, cycle_end_times];
    
end


    