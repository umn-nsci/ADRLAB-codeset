classdef KNN_Decoding_2D < tsd

    % H = KNN_Decoding_2D(G, x,y, options)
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
    %   x,y - tsd of 1D data for decoding
    %   dt - decoding window dt
    %
    % OUTPUTS:
    %   H - decoding histogram (nT(G) x nBins)
    %
    % OPTIONS:
    %    x_min, x_max, x_nBins - decoding bins to use
    %    y_min, y_max, y_nBins - decoding bins to use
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
        x_bins
        x_tsd
        y_bins
        y_tsd
        options
    end

    methods
        function self = KNN_Decoding_2D(G, x, y, dt, options)

            arguments
                G
                x {tsd}
                y {tsd}
                dt {double}

                options.t0 = G.T(1);
                options.t1 = G.T(end);

                options.x_min = nanmin(x.data);
                options.x_max = nanmax(x.data);
                options.x_bins = 32;

                options.y_min = nanmin(y.data);
                options.y_max = nanmax(y.data);
                options.y_bins = 32;

                options.time_bandwidth = 0.005
                options.z_bandwidth = 5;

                options.normalize_over_z = false;
                options.epsilon = 1e-20;
            end

            self@tsd([],[]);

            assert(isa(G, 'Clusterless_KNN'));

            [nSp, kNN] = size(G.knn);
            t_bins = options.t0:dt:options.t1;
            x_bins = linspace(options.x_min, options.x_max, options.x_bins);
            y_bins = linspace(options.y_min, options.y_max, options.y_bins);
            dx = nanmedian(diff(x_bins));
            dy = nanmedian(diff(y_bins));

            t_nn = repmat(G.T, 1, kNN);
            x_nn = reshape(x.data(G.T0(G.knn(:))), size(G.knn));
            y_nn = reshape(y.data(G.T0(G.knn(:))), size(G.knn));

            % just use knn closest, unweighted by "distance"
            H = histcn([t_nn(:) x_nn(:) y_nn(:)], [t_bins inf], [x_bins inf], [y_bins inf]) + options.epsilon;
            H = H/kNN;       
            
            try
                Occ = histcn([x.data(G.T0) y.data(G.T0)], [x_bins inf], [y_bins inf]);
            catch
                Occ = histcn([x.data y.data], [x_bins inf], [y_bins inf], 'AccumData', [nan; diff(x.time)]);
            end
            Occ = reshape(Occ,[1 size(Occ)]);
            H = H ./ repmat(Occ, size(H,1),1,1);
            H(~isfinite(H)) = nan;
            
            [X1, X2, X3] = ndgrid(...
                (-10*dt):dt:(10*dt), ...
                (-10*dx):dx:(10*dx), ...
                (-10*dy):dy:(10*dy));
            X = [X1(:) X2(:) X3(:)];
            sigma = zeros(3);
            sigma(1,1) = options.time_bandwidth;
            sigma(2,2) = options.z_bandwidth;
            sigma(3,3) = options.z_bandwidth;
            C = mvnpdf(X, [0 0 0], sigma);
            H = convn(H, C, 'same');
            
            self.D = H;
            self.T = t_bins'; 
            self.x_bins = x_bins;
            self.y_bins = y_bins;
            self.x_tsd = tsd(self.T, x.data(self.T));
            self.y_tsd = tsd(self.T, y.data(self.T));

            self.options = options;
        end
        
        function display_self(H, options)
            arguments
                H
                options.cscale = 10;
            end
            clf; colormap parula;
            climit = [0 options.cscale*nanmedian(H.D(:))];
            for iT = 1:length(H.T)
                imagesc(H.y_bins, H.x_bins, squeeze(H.D(iT,:,:))); 
                clim(climit);
                hold on; 
                plot(H.y_tsd.data(H.T(iT)), H.x_tsd.data(H.T(iT)), 'mo', ...
                    'MarkerSize', 10, 'MarkerFaceColor', 'k');
                hold off;
                axis xy
                title(num2str(H.T(iT), '%.2f'))
                drawnow;
            end
        end
                
        % ===============
        % tsd replacement functions
        function H_out = restrict(H_in, varargin)
            H0 = H_in.restrict@tsd(varargin{:});
            H_out = H_in;
            H_out.T = H0.T; 
            H_out.D = H0.D;
            H_out.x_tsd = H_in.x_tsd.restrict(varargin{:});            
            H_out.y_tsd = H_in.y_tsd.restrict(varargin{:});
        end

        % ===============
        % WARNING::NOT FULLY TESTED YET
        function Hcr = Crop_and_rotate(H, options)
            arguments
                H
                options.radius = 10;
                options.rotate_to_heading = true;
            end
            Hcr = H;

            % build ROI image space
            w0 = -options.radius; w1 = options.radius; 
            nW = length(w0:w1);
            dx = median(diff(H.x_bins));            
            Hcr.x_bins = linspace(w0 * dx, w1 * dx, nW);
            dy = median(diff(H.y_bins));            
            Hcr.y_bins = linspace(w0*dy, w1*dy, nW);

            % get position and angles
            dx = dxdt(H.x_tsd);
            dy = dxdt(H.y_tsd);
            phi = tsd(dx.time, atan2(dy.data, dx.data));
            phiD = phi.data(H.T);

            Hcr.x_tsd.D = zeros(size(H.x_tsd.D));
            Hcr.y_tsd.D = zeros(size(H.y_tsd.D));

            xB = discretize(H.x_tsd.data(H.T), H.x_bins);
            yB = discretize(H.y_tsd.data(H.T), H.y_bins);

            [nT,nX,nY] = size(H.D);
            Hcr.D = nan(nT,nW,nW);
            for iT = 1:nT
                if ~isnan(xB(iT)) && ~isnan(yB(iT)) && ~isnan(phiD(iT))
                    D0 = padarray(squeeze(H.D(iT,:,:)), [options.radius options.radius]);
                    D1 = squeeze(imcrop(D0, [yB(iT) xB(iT)  w1-w0 w1-w0]));
                    if options.rotate_to_heading
                       D2 = imrotate(D1, phiD(iT), 'nearest', 'crop');
                    end
                    Hcr.D(iT,:,:) = D2;
                end
            end
        end


    end % methods
    
end