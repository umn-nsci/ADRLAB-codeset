function VisualizeEstimate2D(times, estimates, stimulus_bins, stimulus_data, time_range)
% Visualize the decoded estimate in a two dimensional heatmap
%   does not require tsd objects
%   does require a figure to be opened
%
% Parameters
%   times (n_times,):  the sample times
%   estimates (n_times,n_bins): the binned estimate of the stimulus at each time
%   stimulus_bins {n_dims} or (n_dims, n_bins): the stimulus bin centers
%        for each dimension
%
% Optional
%   stimulus_data (n_times, n_dims): the stimulus at the sample times for
%       plotting the true position
%   time_range (1,) or (2,): the range to display the decoding over, given
%       in seconds. If given a singleton, it is assumed to be a start time

    % Sanitize inputs
    if ~iscell(stimulus_bins)
        stimulus_bins = mat2cell(stimulus_bins, [1, 1]);
    end
   
    if ~exist('time_range', 'var') || isempty(time_range)
        time_range = [times(1), times(end)];
    elseif numel(time_range) == 1
        time_range = [time_range, times(end)];
    end
    
    clf; pause(0.1);
    
    for iT = 1:numel(times)
        
        time = times(iT);
        if time < time_range(1) || time > time_range(2)
            continue 
        end
     
        imagesc(stimulus_bins{1}, stimulus_bins{2}, squeeze(estimates(iT,:,:))); 
        title(time); 
                
        % Plot the true position
        if exist('stimulus_data', 'var')
            hold on;
            true_coords = stimulus_data(iT, :);
            plot(true_coords(1), true_coords(2), 'wo', 'MarkerSize', 14, 'MarkerFaceColor', 'w');
            hold off;
        end
        
        drawnow;
end