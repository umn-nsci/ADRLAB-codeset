classdef BayesianDecoding_2D < matlab.mixin.Copyable

    % todo: add theta LFP, theta Q, decoding aligned to theta

    properties
        x
        y
        xR
        yR
        pxs

        dt

        options
    end

    methods

        % --------- constructor
        function B = BayesianDecoding_2D(varargin)
            if nargin==0, return; end
            % call as BayesianDecoding_2D(Q, dt, TC, options)
            % call as BayesianDecoding_2D(sd, dt, options)

            if (isa(varargin{1}, "ctsd") || isa(varargin{1}, "tsd")) && ...
                    (isa(varargin{3}, "TuningCurves_C") || (isa(varargin{3}, "struct") && isfield(varargin{3}, "Hn")))
                varargin{1} = tsd(varargin{1});
                B = B.BayesianDecoding_QTC(varargin{:});
            elseif isa(varargin{1}, "struct") && ...
                    isfield(varargin{1},"S") && isfield(varargin{1},"x") && isfield(varargin{1}, "y")
                B = B.BayesianDecoding_sd(varargin{:});
            else
                error("Unknown calling process: Call as (Q,dt,TC,options) or (sd,dt,options)")
            end
        end

        function B = BayesianDecoding_QTC(B, Q, dt, TC, options)
            arguments
                B
                Q
                dt
                TC

                options.x = [];
                options.x_min = TC.min(1);
                options.x_max = TC.max(1);
                options.x_bins = TC.nBin(1);

                options.y = [];
                options.y_min = TC.min(2);
                options.y_max = TC.max(2);
                options.y_bins = TC.nBin(2);

                options.t0 = Q.starttime;
                options.t1 = Q.endtime;

                options.decoding_func = @BayesianDecoding_NonUniformTime;
            end

            B.options = options;

            if isscalar(dt)
                dt = repmat(dt,size(Q.time));
            else
                assert(numel(dt)==numel(Q.time));
            end

            % limit to t0...t1
            k = Q.T >= options.t0 & Q.T <= options.t1;
            Q.T = Q.T(k); Q.D = Q.D(k,:);
            dt = dt(k);

            % decode
            B0 = options.decoding_func(Q, dt, TC);

            B.x = options.x; B.xR = [options.x_min options.x_max];
            B.y = options.y; B.yR = [options.y_min options.y_max];
            B.pxs = B0.pxs;
        end

        function B = BayesianDecoding_sd(B, sd, dt, options)
            arguments
                B
                sd
                dt

                options.S = sd.S;
                options.x = sd.x;
                options.x_min = nanmin(sd.x.data);
                options.x_max = nanmax(sd.x.data);
                options.x_bins = 64;

                options.y = sd.y;
                options.y_min = nanmin(sd.y.data);
                options.y_max = nanmax(sd.y.data);
                options.y_bins = 64;

                options.t0 = sd.ExpKeys.TimeOnTrack;
                options.t1 = sd.ExpKeys.TimeOffTrack;

                options.TC_min_speed = nan;

                options.decoding_func = @BayesianDecoding_NonUniformTime;
            end
            assert(isstruct(sd) && isfield(sd,'ExpKeys'));

            B.options = options;

            % tuning curves
            x_tc = options.x;
            y_tc = options.y;
            if ~isnan(options.TC_min_speed)
                assert(isscalar(options.TC_min_speed));
                dx = dxdt(sd.x);
                dy = dxdt(sd.y);
                spd = tsd(dx.time, sqrt(dx.data.^2 + dy.data.^2));
                x_tc.D(spd.data(sd.x.time) < options.TC_min_speed) = nan;
                y_tc.D(spd.data(sd.y.time) < options.TC_min_speed) = nan;
            end

            TC = TuningCurves(options.S, ...
                {{x_tc, options.x_min, options.x_max, options.x_bins}, ...
                {y_tc, options.y_min, options.y_max, options.y_bins}});

            % Q and dtQ
            if isscalar(dt)
                Q = MakeQfromS(options.S, dt, 'tStart', options.t0, 'tEnd', options.t1);
                dtQ = repmat(dt,size(Q.time));
            else
                assert(iscell(dt));
                assert(length(dt)==2);
                tStart = dt{1}; tEnd = dt{2};
                k = tStart >= options.t0 & tEnd <= options.t1;
                [Q,dtQ] = MakeQfromS_timebins(options.S, tStart(k), tEnd(k));
            end
            Q = tsd(Q.time, full(Q.data));

            % limit to t0...t1
            k = Q.T >= options.t0 & Q.T <= options.t1;
            Q.T = Q.T(k); Q.D = Q.D(k,:);
            dtQ = dtQ(k);

            % decode
            B0 = options.decoding_func(Q, dtQ, TC);

            B.x = options.x; B.xR = [options.x_min options.x_max];
            B.y = options.y; B.yR = [options.y_min options.y_max];
            B.pxs = B0.pxs;
        end

        % ========== SMOOTHING
        function B1 = smooth2d(B0, sigma)
            % smooths the pxs in 2D using Gaussian with sigma (sigma in bin units NOT xy)
            % returns NEW object with smoothing so that it doesn't destroy current object

            D = B0.pxs.D;
            D(isnan(D)) = 0;  % convolution spreads nans - would be better to use fillmissing, but that is very slow   
            kernel3d(1,:,:) = fspecial('gaussian', [10 10]*sigma, sigma);
            if canUseGPU
                kernel3d=gpuArray(kernel3d);             
                D = gpuArray(D);
            end
            Z = convn(D,kernel3d,'same');
            if canUseGPU
                Z = gather(Z);
            end
            B1 = copy(B0);
            B1.pxs = tsd(B0.time, Z);
        end

       
        % ========== RESTRICT
        function B1 = restrict(B0, t0, t1)
            B1 = BayesianDecoding_2D();
            B1.dt = B0.dt; B1.xR = B0.xR; B1.yR = B0.yR; B1.options = B0.options;
            B1.x = B0.x.restrict(t0, t1);
            B1.y = B0.y.restrict(t0, t1);
            B1.pxs = B0.pxs.restrict(t0,t1);        
        end
        % ========== MEASURES
        function T = time(B)
            T = B.pxs.T;
        end        
        function D = data(B, t0)
            arguments
                B
                t0 = [];
            end
            if isempty(t0)
                D = B.pxs.D;
            else
                D = B.pxs.data(t0);
            end
        end
        function D = D(B, iT)
            if nargin==1
                D = B.pxs.D;
            else
                D = B.pxs.D(iT,:,:);
            end
        end

        function H = entropy(B) % entropy of each panel
            [nT,nX,nY] = size(B.pxs.D);
            eps = 1e-300;
            D = B.pxs.D; D = reshape(D, nT,[]);
            D(isnan(D))=0;
            H = -sum(D .* log2(D+eps),2);
            H = tsd(B.time, H / log2(nX * nY));
        end

        function [x,y] = maxloc(varargin); [x,y] = loc(varargin{:}, locfunc="max"); end
        function [x,y] = comloc(varargin); [x,y] = loc(varargin{:}, locfunc="com"); end
        function [x,y] = loc(B, T, options) % location of maximum at each panel
            arguments
                B
                T = [];
                options.locfunc (1,1) string {ismember(options.locfunc, ["max", "com"])} = 'max'; 
            end      
            if isempty(T); T = B.time; end                

            D = B.data(T);
            [nT,nX,nY] = size(D);
            D(isnan(D))=0; D = reshape(D, nT,[]);
            switch options.locfunc
                case "max"
                    [m, ixy] = max(D,[],2);
                    [x0, y0] = ind2sub([nX nY], ixy);
                case "com"
                    [X,Y] = ndgrid(1:nX, 1:nY); X=X(:); Y=Y(:);
                    D = D ./ sum(D, 2);  % should not be necessary, but normalize each panel to sum to 1
                    x0 = D * X;
                    y0 = D * Y;
                otherwise
                    error("Unknown location determination function");
            end
            x0 = B.xR(1) + x0/nX * (B.xR(end) - B.xR(1));
            y0 = B.yR(1) + y0/nY * (B.yR(end) - B.yR(1));
            x = tsd(T, x0);
            y = tsd(T, y0);
        end
        
        function D = dist2xy(B, x, y, options) % distance to an x,y location for each panel
            arguments
                B
                x (1,1) tsd;
                y (1,1) tsd;
                options.locfunc (1,1) string {ismember(options.locfunc, ["max", "com"])} = 'max'; 
            end
            [x0,y0] = B.loc(locfunc=options.locfunc);
            xL = x.data(B.time);
            yL = y.data(B.time);
            D = sqrt((x0.data - xL).^2 + (y0.data - yL).^2);
        end

        function D = dist2self(B, options) % distance to self for each panel
            arguments
                B
                options.locfunc (1,1) string {ismember(options.locfunc, ["max", "com"])} = 'max';
            end
            D = dist2xy(B, B.x, B.y, locfunc=options.locfunc);
        end

        % ========== DISPLAY
        % ----- allocentric

        function display_allocentric(B, options)
            arguments
                B

                options.t0 = B.pxs.starttime;
                options.t1 = B.pxs.endtime;

                options.tail = 1;

                options.cR = [0 0.1* nanmax(B.pxs.D(:))];
                options.colormap = colormap_channel([0 1 1]);

                options.step = false;
                options.use_log = false;

            end

            clf; colormap(options.colormap);
            iX = find(B.pxs.T >= options.t0 & B.pxs.T <= options.t1);
            for iT = iX'

                hold off
                D0 = squeeze(B.pxs.D(iT,:,:));
                if options.use_log
                    D0 = log(D0);
                end
                imagesc(B.xR, B.yR, D0'); axis xy;
                if ~isnan(options.cR)
                    clim(options.cR);
                end
                axis xy; %axis square;
                hold on

                if ~isempty(B.x) && ~isempty(B.y)
                    plot(B.x.data(B.pxs.T(iT)), B.y.data(B.pxs.T(iT)), 'o', 'MarkerFaceColor','m', 'MarkerEdgeColor', 'w');
                    if options.tail > 0
                        x0 = B.x.restrict(B.pxs.T(iT) - options.tail, B.pxs.T(iT));
                        y0 = B.y.restrict(B.pxs.T(iT) - options.tail, B.pxs.T(iT));
                        x1 = B.x.restrict(B.pxs.T(iT), B.pxs.T(iT) + options.tail);
                        y1 = B.y.restrict(B.pxs.T(iT), B.pxs.T(iT) + options.tail);
                        plot(x0.data, y0.data, 'r-', x1.data, y1.data, 'c-', 'LineWidth', 2);
                    end
                end
                stitle('frame %d, @ %.3f', iT, B.pxs.T(iT));
                drawnow;
                if islogical(options.step) & options.step; pause;
                elseif options.step > 0; pause(options.step);
                end

            end
        end

        % ----- egocentric
        function display_egocentric(B, options)
            arguments
                B

                options.t0 = B.pxs.starttime;
                options.t1 = B.pxs.endtime;

                options.tail = 1;

                options.wx = B.options.x_bins/2;
                options.wy = B.options.y_bins/2;

                options.cR = [min(B.pxs.D(:)) 0.1* max(B.pxs.D(:))];
                options.colormap = colormap_channel([0 1 1]);

                options.rotate = false;
            end

            if options.rotate
                dx = dxdt(B.x);
                dy = dxdt(B.y);
                phi = tsd(dx.time, rad2deg(atan2(dy.data, dx.data)));
            end

            [xN, yN] = size(squeeze(B.pxs.D(1,:,:)));
            xC = mean(B.xR); yC = mean(B.yR);

            clf; colormap(options.colormap);
            iX = find(B.pxs.T >= options.t0 & B.pxs.T <= options.t1);
            for iT = iX'
                if ~isnan(B.x.data(B.pxs.T(iT))) && ~isnan(B.y.data(B.pxs.T(iT)))

                    hold off
                    D0 = squeeze(B.pxs.D(iT,:,:));
                    D0(isnan(D0)) = 0;
                    x_shift = xN * (B.x.data(B.pxs.T(iT)) - xC)/diff(B.xR);
                    y_shift = yN * (B.y.data(B.pxs.T(iT)) - yC)/diff(B.yR);
                    D1 = imtranslate(D0, [-y_shift -x_shift], "linear", "FillValues", nan);
                    D2 = imcrop(D1, [xN/2-options.wx yN/2-options.wy 2*options.wx, 2*options.wy]);

                    if options.rotate
                        D0 = imrotate(D2, phi.data(B.pxs.T(iT)), "bilinear","crop");
                    else
                        D0 = D2;
                    end

                    imagesc((B.options.x_max - B.options.x_min)/xN * [-options.wx options.wx], ...
                        (B.options.y_max - B.options.y_min)/yN * [-options.wy options.wy], D0');
                    axis xy;
                    hold on

                    plot(0, 0, 'o', 'MarkerFaceColor','y', 'MarkerEdgeColor', 'w');
                    if options.tail > 0
                        x1 = B.x.restrict(B.pxs.T(iT), B.pxs.T(iT) + options.tail);
                        y1 = B.y.restrict(B.pxs.T(iT), B.pxs.T(iT) + options.tail);
                        h = plot(x1.data - B.x.data(B.pxs.T(iT)), y1.data - B.y.data(B.pxs.T(iT)), 'c-', 'LineWidth', 2);
                        if options.rotate
                            rotate(h, [0 0 1], phi.data(B.pxs.T(iT)), [0 0 0])
                        end
                    end
                    title(num2str(B.pxs.T(iT)));
                    drawnow;
                end
            end
        end
    end % methods

    % TESTING
    methods (Static)
        function Test(options)
            arguments
                options.nC = 100;
                options.resolution = 0.01;
                options.display = @display_allocentric;
            end

            T = 0:0.033:25;
            X = sin(T);
            Y = linspace(-1,1,length(T));
            x = tsd(T',X');
            y = tsd(T',Y');

            X0 = -1:options.resolution:1; Y0 = X0;
            [X0,Y0] = ndgrid(X0,Y0);
            X0 = [X0(:); X0(:); X0(:)]; Y0 = [Y0(:); Y0(:); Y0(:)];
            T0 = 0.033 * (1:length(X0));

            FR = 0.03;
            nC = options.nC;
            cx = rand(nC,1) * 2 - 1;
            cy = rand(nC,1) * 2 - 1;

            S0 = cell(nC,1);
            S = cell(nC,1);
            for iC = 1:nC
                spike = rand(length(T0),1) < FR * mvnpdf([X0,Y0], [cx(iC) cy(iC)], 0.01 * eye(2));
                S0{iC} = ts(T0(spike));

                spike = rand(length(T),1) < FR * mvnpdf([x.data,y.data], [cx(iC) cy(iC)], 0.01 * eye(2));
                S{iC} = ts(T(spike));
            end

            Q = MakeQfromS(S, 0.05);
            TC = TuningCurves(S0, {tsd(T0,X0) tsd(T0,Y0)});
            B = BayesianDecoding_2D(Q, Q.dt, TC, 'x', x, 'y', y);

            options.display(B);
        end
    end
end % class