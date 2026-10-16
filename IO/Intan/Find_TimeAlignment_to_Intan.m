function [spike_indices,fs] = Find_TimeAlignment_to_Intan(spike_times, time_alignment_file, options)

% spike_indices = Find_TimeAlignment(S, time_alignment_file)
% INPUTS
%   spike_times = an array of times 
%   time_alignment_file
% OUTPUTS
%   spike_indices = where in the time_alignment_file the spike was

arguments
    spike_times
    time_alignment_file
    options.fix_deviations = 10;  % how far outside the median to fix
end

T = ReadTimeFile(time_alignment_file);
IX = (1:length(T))';
if options.fix_deviations > 0
    T = Fix_Deviations_TimeAlignment_to_Intan(T, fix_deviations = options.fix_deviations);    
end

T = T + IX/length(IX)/10000;     
spike_indices = interp1(T, IX, spike_times, 'nearest');

fs = median(1./diff(T));
