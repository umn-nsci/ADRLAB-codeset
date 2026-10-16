classdef Clusterless_KNN < handle
    
    % G = Clusterless_KNN(F, options)
    %
    % CLUSTERLESS STEP 2:
    % finds the k nearest neighbors in neural space.
    %
    % INPUTS:
    %    F - output from Clusterless.Gather_Features (step 1)
    %
    % OUTPUTS:
    %    G - struct containing
    %       T0 - times from F object (the knn indices refer to these times)
    %       T - spike decoding times (nT)
    %       knn - k nearest neighbors (nT x k)
    %       F_options
    %
    % OPTIONS
    %      train_set, test_set :
    %           if empty = use all.
    %           if a single number between 0 and 1 = use a random proportion of the spikes.
    %           if logical of length F.T, use those times.
    %           if two numbers, then uses the times between those two times.
    %      sensor_bandwidth: uses sensors within this range of the keysite
    %           (largest amplitude of feature).  In um (channel map units).
    %      knn: number of nn to find
    %
    % ADR 2025-02-01
    
    properties
        T0 % training set
        T % testing set
        knn % k nearest neighbors
        options
    end
    
    methods
        function G = Clusterless_KNN(F, options)
            
            arguments
                F 
                
                options.train_set = [];
                options.test_set = [];  % empty = use all, a boolean matching F, or pair meaning between t0 and t1
                options.sensor_bandwidth = 100;
                options.knn = 100;
                
                options.display = true;
            end
            assert(isa(F, 'Clusterless_Features'));
            
            [nSp, nCh] = size(F.feature);
            
            % keysite
            [~, keysite] = feval(F.comparison_function, F.feature, [], 2);
            
            feature = gpuArray(F.feature);
            
            function t = find_set(s)
                % test set
                if isempty(s)   % use all
                    t = 1:nSp;
                elseif isscalar(s) && s > 0 && s < 1
                    t = 1:nSp;
                    t = t(rand(nSp,1) < s);
                elseif length(s)==length(F.T) && islogical(s)
                    t = 1:nSp;
                    t = t(s);
                elseif length(s)==2 && s(2) > s(1)
                    iX0 = binsearch(F.T, s(1));
                    iX1 = binsearch(F.T, s(2));
                    t = iX0:iX1;
                else 
                    t = [];
                end
            end

            test_set = gpuArray(find_set(options.test_set));
            train_set = gpuArray(find_set(options.train_set));
            
            G.T0 = F.T(train_set);
            G.T = F.T(test_set);
            nTest = length(test_set);
            
            % Go
            nn = gpuArray(nan(nTest, options.knn, 'single'));
            
            feature_training = feature(train_set,:);
            if options.display, fprintf('%d: ', nTest); t0 = tic; lastTest = 1; end
            for iTest = 1:nTest
                if options.display && toc(t0) > 60
                    fprintf('...%d (%d in %.2f s, %.0f sec [%.2f min] to go)\n', iTest, iTest-lastTest, toc(t0), ...
                        toc(t0)/(iTest-lastTest)*(nTest-iTest), toc(t0)/(iTest-lastTest)*(nTest-iTest)/60);
                    lastTest = iTest; t0 = tic;
                end
                test_spike = test_set(iTest);
                k = F.D_site2site(:,keysite(test_spike)) < options.sensor_bandwidth;
                D2spike = mean(abs(feature_training(:,k) - feature(test_spike,k)), 2, "omitnan");
                [D0, nn0] = mink(D2spike, options.knn+1);
                nn(iTest,:) = nn0(2:end);
            end
            if options.display, fprintf('done.\n'); end
            
            G.knn = nn;                       
        end
    end
end