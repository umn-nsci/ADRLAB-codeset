classdef Clusterless_Features_NeuralynxTT < Clusterless_Features
    
    % F = Clusterless_Features_NeuralynxTT(S, raw_TT, options);
    
    properties
        options;
    end
    
    methods
                
        function F = Clusterless_Features_NeuralynxTT(sd, raw_files_location, options)
            arguments
                sd
                raw_files_location
                
                options.limit = true(size(sd.S));
                options.precision = 'single';
            end
            F@Clusterless_Features();
            F.options = options;
                        
            % spike times
            S = sd.S(options.limit);
            fn = sd.fn(options.limit);

            % TT list                      
            which_TT = cellfun(@(x)x(17:20), fn, "UniformOutput", false);
            unique_TT = unique(which_TT);
            nTT = length(unique_TT);
            
            hW = waitbar(0);
            spike_times = cell(nTT,1);
            peak_within_TT = cell(nTT,1);     
            TT = cell(nTT,1);
            for iTT = 1:nTT
                waitbar(iTT/nTT, hW, unique_TT{iTT});
                this_TT_fn = FindFile(['*' unique_TT{iTT} '*.ntt'], 'StartingDirectory', raw_files_location);
                these_fn = strcmp(which_TT, unique_TT{iTT});
                [T,WV] = LoadTT_NeuralynxNT(this_TT_fn);
                
                spike_times{iTT} = cell2mat(cellfun(@data, S(these_fn), "UniformOutput", false));
                spike_indices = arrayfun(@(t)binsearch(T, t), spike_times{iTT});
                peak_within_TT{iTT} = max(WV(spike_indices, :,:), [], 3);
                TT{iTT} = repmat(iTT, size(spike_indices));
            end
            delete(hW);
            
            % build pseudo-probe
            F.D_site2site = inf(nTT*4,nTT*4);
            for iTT = 1:nTT
                F.D_site2site((iTT-1)*4 + (1:4), (iTT-1)*4 + (1:4)) = zeros(4,4);
            end
            
            % peak
            spike_times = cell2mat(spike_times);
            peak_within_TT = cell2mat(peak_within_TT);
            TT = cell2mat(TT);
            
            nSpikes = length(spike_times);
            peak = nan(nSpikes, nTT*4);
            for iSpike=1:nSpikes
                peak(iSpike, (TT(iSpike)-1)*4 + (1:4)) = peak_within_TT(iSpike,:);
            end
            
            [spike_times, order] = sort(spike_times);
            peak = peak(order, :);
            
            function N = normstd(x)
                N = normalize(x(:), 'zscore', 'robust');
                N = reshape(N, size(x));
            end
     
            F.T = single(spike_times);
            F.feature = normstd(peak);
            
            F.comparison_function = @max;
        end
    end
end