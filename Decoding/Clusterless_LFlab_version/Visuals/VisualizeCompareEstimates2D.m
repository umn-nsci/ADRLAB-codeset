function VisualizeCompareEstimates2D(titles, times, estimates, stimulus_bins, stimulus_data, time_range)
% Visualize the several decoded estimates in a two dimensional heatmap grid
%   does not require tsd objects
%   requires temporal resolution of decodings to be the same
%
% Parameters
%   titles {n_decodings,}: a cell array of titles for the decodings
%   times (n_times,):  the sample times
%   estimates {n_decodings,}: a cell array containing estimates of shape
%        (n_times,n_bins) the binned estimate of the stimulus at each time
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
    
    % Build a grid
    n_decodings = numel(titles);
    n_tile = ceil(n_decodings / 2);
    if n_decodings == 2
        n_tile_x = 1;
        n_tile_y = 2;
    else
        n_tile_x = n_tile;
        n_tile_y = n_tile;
    end
    
    clf; pause(0.1);
    
    for iT = 1:numel(times)
        
        time = times(iT);
        if time < time_range(1) || time > time_range(2)
            continue 
        end
        
        for iP = (1:n_decodings)
            p = estimates{iP};
            subplot(n_tile_x, n_tile_y, iP);
            
            imagesc(stimulus_bins{1}, stimulus_bins{2}, squeeze(p(iT,:,:))); 
            title({titles{iP}, time}); 
                
            % Plot the true position
            if exist('stimulus_data', 'var')
                hold on;
                true_coords = stimulus_data(iT, :);
                plot(true_coords(1), true_coords(2), 'wo', 'MarkerSize', 14, 'MarkerFaceColor', 'w');
                hold off;
            end
            
        end
        drawnow;
end