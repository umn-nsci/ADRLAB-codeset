function [ asymmetry ] = WaveformAsymmetry( times, data )
% Find the asymmetry in a cyclic waveform signal
%
% If data is given, times and data are assumed to be equal length signal
%   vectors from which cycle times will be calculated.
% If just times is given, it is expected to be a (n_cycles, 3) matrix
%   containing start time, midpoint time, and end time.

    if exist('data', 'var') && ~isempty(data)
        disp('WaveformAsymmetry :: Signal data provided, calculating cycle times...')
        [ ~, cycle_times ] = WaveformPhase_new(times, data);
    else
        cycle_times = times;
    end
    
    diffs = diff(cycle_times');
    asymmetry = diffs(1, :) ./ diffs(2, :);
    
end

