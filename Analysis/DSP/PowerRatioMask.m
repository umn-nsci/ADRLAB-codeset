function [ mask ] = PowerRatioMask( signal_times, signal_data )
% Build a mask of signal times to keep when the ratio of the power of two
% bands of frequencies within a signal is within a range. Defaults to the
% theta/delta ratio.

    FilterOrder = 256;
    
    % Default A filter is THETA
    A_low = 6;
    A_high = 10;
    
    % Default B filter is DELTA
    B_low = 2;
    B_high = 5;
    
    Ratio_min = 2;
    Ratio_max = 2E5;
    
    % Broadband filter the signal
    sample_rate =  1.0 / nanmedian(diff(signal_times));
    
    A_filt = fir1(FilterOrder, [A_low / (sample_rate/2); A_high / (sample_rate / 2)], 'bandpass'); 
    A_signal = filtfilt(A_filt, 1, signal_data);
    
    B_filt = fir1(FilterOrder, [B_low / (sample_rate/2); B_high / (sample_rate / 2)], 'bandpass'); 
    B_signal = filtfilt(B_filt, 1, signal_data);
    
    % Get the ratio of A to B
    ratio = A_signal ./ B_signal;
   
    mask = and(ratio < Ratio_max, ratio > Ratio_min);
    
end