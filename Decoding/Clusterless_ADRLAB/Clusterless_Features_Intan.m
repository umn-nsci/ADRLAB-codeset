classdef Clusterless_Features_Intan < Clusterless_Features
    
    % F = Clusterless_Features_Intan(S, ...
    %           channel_map_fn, time_alignment_fn, raw_files_location, ...
    %           options)
    %
    % CLUSTERLESS STEP 1:
    % Calculates the parameters for each spike - finds the neural space.
    % Filters the raw data using the Intan_biquad_filter.
    % Note, caches the filtered data because the filtering process is slow
    %
    % INPUTS:
    %     S - list of spike times (cell array of ts)
    %     channel_map_fn - file name of channel map
    %     time_alignment_file -
    %     raw_files_location - directory of where to find the raw files
    %           (raw files are found from the the channel map)
    %
    % OUTPUTS:
    %    F - struct containing
    %       T - times of the spikes (sorted) (nSp)
    %       feature - depth of the valley (nSp x nCh)
    %       D_site2site - from channel map
    %       options
    %
    % OPTIONS
    %    window = -16:32
    %    precision = 'single'  (saves a lot of space!)
    %
    % ADR 2025-02-01
    
    properties
        channel_map_fn;
        time_alignment_fn;
        raw_files_location;
        filtered_files_location;
        options;
    end
    
    methods
        function F = Clusterless_Features_Intan(S, channel_map_fn, time_alignment_fn, raw_files_location, options)
            
            arguments
                S {cell}
                channel_map_fn {string}
                time_alignment_fn {string}
                raw_files_location {string}
                
                options.window = -16:32;
                options.precision = 'single';
            end
            
            % initialize
            F@Clusterless_Features();
            F.options = options;
            F.channel_map_fn = channel_map_fn;
            F.time_alignment_fn = time_alignment_fn;
            F.raw_files_location = raw_files_location;
            F.filtered_files_location = fullfile(F.raw_files_location, "FILTERED");
            
            % calculate spike times
            spike_times = cell2mat(cellfun(@data, S, "UniformOutput", false));
            spike_times = sort(spike_times);
            
            spike_indices = Find_TimeAlignment_to_Intan(spike_times, time_alignment_fn);
            nSpikes = length(spike_indices);
            
            % fs
            rhd = load(fullfile(raw_files_location, "rhd2000.mat"));
            fs = rhd.frequency_parameters.amplifier_sample_rate;
            
            % raw files
            J = Read_JSON_Channel_Map(channel_map_fn);
            nChannels = length(J.fnames_raw);
            raw_files_list = cellfun(@(fn) fullfile(F.raw_files_location, fn), J.fnames_raw, "UniformOutput", false);
            
            % site to site
            F.D_site2site = sqrt((J.xcoords - J.xcoords').^2 + (J.ycoords-J.ycoords').^2);
 
            % filter (caches data)
            filtered_file_list = Filter_Probe(raw_files_list, fs, filter_type = 'highpass2', ...
                output_directory = F.filtered_files_location);
            
            % read waveforms and calculate parameters
            % currently hardcoding peak, valley, peak_loc, valley_loc
            valley = nan(nSpikes,nChannels, options.precision);
            F.comparison_function = @min;
            
            hW = waitbar(0);
            for iCh = 1:nChannels
                if J.connected(iCh)
                    [~,fn] = fileparts(filtered_file_list{iCh});
                    fn = strrep(fn, '_', '-');
                    waitbar(iCh/nChannels, hW, fn);
                    
                    D = LoadIntanRaw(filtered_file_list{iCh});
                    
                    first_good_spike = find(spike_indices > 2*options.window(1), 1, 'first');
                    last_good_spike = find(spike_indices < (length(D) - 2*options.window(end)), 1, 'last');
                    for iSp = first_good_spike:last_good_spike
                        wv = D(spike_indices(iSp) + options.window);
                        [valley(iSp,iCh), valley_loc] = min(wv);
                    end
                end
            end
            delete(hW);
            
            %======= continue
            % fill features
            function N = normstd(x)
                N = normalize(x(:), 'zscore', 'robust');
                N = reshape(N, size(x));
            end
            
            F.T = single(spike_times);
            F.feature = normstd(valley);
            
        end
    end
end
