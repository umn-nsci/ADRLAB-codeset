classdef KNN_Decoding_1D < tsd

    % H = KNN_Decoding_1D(G, z, options)
    %
    % CLUSTERLESS STEP 3:
    % puts the knn into a histogram
    % normalizes by occupancy
    % convolves with a gaussian in space and z
    % normalizes to sum to 1 after convolution.
    % this is the decoding
    %
    % Note: does not currently use the distance parameter,
    % simply takes the knn as the decoding.
    %
    % To display call H.display_self();
    %
    % INPUTS:
    %   G - Clusterless_KNN object (step 2)
    %   z - tsd of 1D data for decoding
    %   dt - decoding window dt
    %
    % OUTPUTS:
    %   H - decoding histogram (nT(G) x nBins)
    %
    % OPTIONS:
    %    z_min, z_max, z_nBins - decoding bins to use
    %    t0 = G.T(1)
    %    t1 = T.T(end)
    %    time_bandwidth = 0.05 (gaussian convolution in time)
    %    z_bandwidth = 5 (gaussian convolution in space)
    %    display = true
    %
    % ADR 2025-02-01
    %
    % ADR 2025-02-11 Transitioned to be a subclass of tsd
    % now remembers the calling components and knows how to display itself
    

    properties
        z_bins
        z_tsd
        options
    end

    methods
        function self = KNN_Decoding_1D(G, z, dt, options)

            arguments
                G
                z {tsd}
                dt {double}

                options.t0 = G.T(1);
                options.t1 = G.T(end);

                options.z_min = nanmin(z.data);
                options.z_max = nanmax(z.data);
                options.z_bins = 64;

                options.time_bandwidth = 0.005
                options.z_bandwidth = 5;

                options.normalize_over_z = true;
            end

            self@tsd([],[]);

            assert(isa(G, 'Clusterless_KNN'));

            epsilon = 1e-10;

            [nSp, kNN] = size(G.knn);
            t_bins = options.t0:dt:options.t1;
            z_bins = linspace(options.z_min, options.z_max, options.z_bins);
            dz = nanmedian(diff(z_bins));

            t_nn = repmat(G.T, 1, kNN);
            z_nn = reshape(z.data(G.T0(G.knn(:))), size(G.knn));

            % just use knn closest, unweighted by "distance"
            H = histcn([t_nn(:) z_nn(:)], [t_bins inf], [z_bins inf]) + epsilon;
            H = H/kNN;       
            
            try
                Occ = histcn(z.data(G.T0), [z_bins inf]);
            catch
                Occ = histcn(z.data, z_bins, 'AccumData', [nan; diff(z.time)]);
            end
            H = H ./ Occ';            

            Cx = normpdf((-10*dt):dt:(10*dt),0,options.time_bandwidth); Cx = Cx/sum(Cx);
            Cy = normpdf((-10*dz):dz:(10*dz),0,options.z_bandwidth); Cy = Cy/sum(Cy);
            C = Cx' * Cy;
            H = conv2(H, C, 'same');
            
            if options.normalize_over_z
                H = H ./ sum(H,2);
            end

            self.D = H;
            self.T = t_bins';
            self.z_bins = z_bins;
            self.z_tsd = tsd(self.T, z.data(t_bins));
            self.options = options;
        end
        
        function display_self(H,options)
            arguments
                H
                options.ax = [];
                options.normalize = false;
            end
            if isempty(options.ax); clf; else axes(options.ax); end
            if options.normalize
                D0 = normalize(H);
            else
                D0 = H.D;
            end
            imagesc(H.T, H.z_bins, D0'); colormap jet; hold on
            plot(H.z_tsd.time, H.z_tsd.data, 'w'); hold on
            xlim([H.T(1) H.T(end)]);
            axis xy            
        end

        function D0 = normalize(H)
            D0 = H.D;
            if ~H.options.normalize_over_z
                for iT = 1:length(H.T)
                    D0(iT,:) = D0(iT,:)/sum(D0(iT,:));
                end
            end
        end

        function E = entropy(H)
            D0 = normalize(H);
            E = -sum(D0' .* log2(D0'));
        end
                
        % ===============
        % tsd replacement functions
        function H_out = restrict(H_in, varargin)
            H0 = H_in.restrict@tsd(varargin{:});
            H_out = H_in;
            H_out.T = H0.T; 
            H_out.D = H0.D;
            H_out.z_tsd = H_in.z_tsd.restrict(varargin{:});            
        end
    end
    
end