classdef BayesianDecoding_1D < matlab.mixin.Copyable

    % Matches KNN_Decoding_1D so it can be used as such
    % call as BayesianDecoding_1D(Q, dt, TC, z)
    %    Q and dt must be the same size or dt must be a scalar
    %    OPTIONS: z_min, z_max, z_bins, t0, t1, decoding_func
    % call as BayesianDecoding_1D(B, z)
    %    where B is a Bayesian Decoding object or struct
    % call as BayesianDecoding_1D(sd, dt)
    %    dt is either a scalar or a cell of {tStart, tEnd} as a pair (such as theta_start, theta_end)
    %    OPTIONS: S=sd.S, z=sd.z, z_min, z_max, t0, t1, decoding_func
    %             TC_min_speed=nan (if >0, limits tuning curves)
    %
    % for variable dt (such as Theta decoding), use the <Q, dt, TC, z> call method
    %
    % OPTIONS
    %
    % to display, call display_self
    % allows restrict
    %
    % ADR 2026-09-27

    properties
        z
        zR

        pxs
        dt

        options
    end

    methods (Static, Access = public)
        function B = from_QTC(Q, dt, TC, z, options)

            % for not cross validated: call as Q, dt, TC, z
            % for yes cross validated: call as {Q1,Q2}, {dt1,dt2}, {TC2, TC1}, z

            arguments
                Q, dt, TC, z
                options.decoding_func = @BayesianDecoding_NonUniformTime;
            end

            B = BayesianDecoding_1D;
            B.options = options;

            if ~iscell(Q) 
                Q = {Q}; dt = {dt}; TC = {TC};
                B.options.cross_validated = false;
            else % Q is a cell so cross_validate
                assert(iscell(dt) && iscell(TC));
                nCV = length(Q);
                assert(length(Q)==length(dt) && length(Q)==length(TC));
                B.options.cross_validated = nCV;
                for iQ = 2:nCV
                    assert(TC{iQ}.min==TC{1}.min && TC{iQ}.max==TC{1}.max && TC{iQ}.nBin==TC{1}.nBin);
                end
            end

            B0 = options.decoding_func(Q{1}, dt{1}, TC{1});
            B.pxs = B0.pxs;
            B.dt = tsd(B0.pxs.time, dt{1});
            for iQ = 2:length(Q)  % number of cross_validations
                B1 = options.decoding_func(Q{iQ}, dt{iQ}, TC{iQ});
                B.pxs = merge(B.pxs, B1.pxs);
                B.dt = merge(B.dt, tsd(B1.pxs.time, dt{iQ}));
            end
            B.z = z;
            B.zR = linspace(TC{1}.min, TC{1}.max, TC{1}.nBin);
        end

        function B = from_B(B0, z)
            B = BayesianDecoding_1D;
            B.options = [];
            assert(isscalar(B0.min));
            B.pxs = B0.pxs;
            B.zR = linspace(B0.min, B0.max, B0.nBin);
            B.dt = tsd(B0.pxs.time, nan(size(B0.pxs.time)));
            B.z = z;
        end

        function B = from_sd(sd, dt, options)
            arguments
                sd, dt

                options.S = sd.S;
                options.z = sd.z;
                options.z_min = nanmin(sd.z.data);
                options.z_max = nanmax(sd.z.data);
                options.z_bins = 64;

                options.t0 = sd.ExpKeys.TimeOnTrack;
                options.t1 = sd.ExpKeys.TimeOffTrack;

                options.TC_min_speed = nan;
                options.cross_validate = false;

                options.decoding_func = @BayesianDecoding_NonUniformTime;
            end
            assert(isstruct(sd) && isfield(sd,'ExpKeys'));

            % Q and dtQ
            if isscalar(dt)
                Q = MakeQfromS(options.S, dt, 'tStart', options.t0, 'tEnd', options.t1);
                dtQ = repmat(dt,size(Q.time));
            else
                assert(iscell(dt));
                assert(numel(dt)==2);
                assert(numel(dt{1})==numel(dt{2}));
                tStart = dt{1}; tEnd = dt{2};
                k = tStart >= options.t0 & tEnd <= options.t1;
                [Q,dtQ] = MakeQfromS_timebins(options.S, tStart(k), tEnd(k));
            end
            Q = tsd(Q.time, full(Q.data));

            % limit to t0...t1
            k = Q.T >= options.t0 & Q.T <= options.t1;
            Q.T = Q.T(k); Q.D = Q.D(k,:);
            dtQ = dtQ(k);

            % cross validate
            if options.cross_validate
                Q1 = Q; Q1.T = Q1.T(1:2:end); Q1.D = Q1.D(1:2:end,:); dt1 = dtQ(1:2:end);
                Q2 = Q; Q2.T = Q2.T(2:2:end); Q2.D = Q2.D(2:2:end,:); dt2 = dtQ(2:2:end);
                Q = {Q1, Q2};
                dtQ = {dt1, dt2};
            end

            % tuning curves
            z_tc = options.z;
            if ~isnan(options.TC_min_speed)
                assert(isscalar(options.TC_min_speed));
                dz = dxdt(sd.z);
                dz = tsd(dz.time, abs(dz.data));
                z_tc.D(dz.data(sd.z.time) < options.TC_min_speed) = nan;
            end

            if options.cross_validate
                TC1 = TuningCurves_FromQ(Q1, ...
                    {{z_tc, options.z_min, options.z_max, options.z_bins}}, ...
                    dt = dt1);
                TC2 = TuningCurves_FromQ(Q2, ...
                    {{z_tc, options.z_min, options.z_max, options.z_bins}}, ...
                    dt = dt2);
                TC = {TC2, TC1}; % note the inversion this breaks the tautology
            else
                TC = TuningCurves_C(options.S, ...
                    {{z_tc, options.z_min, options.z_max, options.z_bins}});
            end

            % decode
            B = BayesianDecoding_1D.from_QTC(Q, dtQ, TC, sd.z, ...
                decoding_func=options.decoding_func);
            B.options.from_sd_options = options;
        end
    end

    methods
        % ========== RESTRICT
        function B1 = restrict(B0, t0, t1)
            B1 = BayesianDecoding_1D();
            B1.options = B0.options;
            B1.zR = B0.zR;

            B1.z = B0.z.restrict(t0, t1);
            B1.dt = B0.dt.restrict(t0,t1);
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

        function H = entropy(B, options) % entropy of each panel
            arguments
                B
                options.as_tsd = false;
            end
            [nT,nZ] = size(B.pxs.D);
            eps = 1e-300;
            D = B.pxs.D;
            D(isnan(D))=0;
            H = -sum(D .* log2(D+eps),2);
            H = H / log2(nZ);
            if options.as_tsd
                H = tsd(B.time, H);
            end
        end

        function z = maxloc(varargin); z = loc(varargin{:}, locfunc="max"); end
        function z = comloc(varargin); z = loc(varargin{:}, locfunc="com"); end
        function z = loc(B, T, options) % location of maximum at each panel
            arguments
                B
                T = [];
                options.locfunc (1,1) string {ismember(options.locfunc, ["max", "com"])} = 'max';
                options.as_tsd = false
            end
            if isempty(T); T = B.time; end

            D = B.data(T);
            switch options.locfunc
                case "max"
                    [m, iZ] = max(D,[],2, 'omitnan');
                    z0 = B.zR(iZ);
                case "com"
                    D = D ./ sum(D, 2, 'omitnan');  % should not be necessary, but normalize each panel to sum to 1
                    D(isnan(D)) = 0;
                    z0 = D * B.zR';
                otherwise
                    error("Unknown location determination function");
            end
            if options.as_tsd
                z = tsd(T, z0);
            else
                z = z0;
            end
        end

        % ========== DISPLAY
        function show(varargin), display_self(varargin{:}); end

        function display_self(B, options)
            arguments
                B
                options.ax = [];
                options.normalize = false;
            end
            if isempty(options.ax); clf; else, axes(options.ax); end
            if options.normalize
                D0 = B.pxs.data./sum(B.pxs.data, 2, 'omitnan');
            else
                D0 = B.pxs.data;
            end

            if all(B.dt.data==B.dt.D(1))
                imagesc(B.pxs.time, B.zR, D0'); colormap jet; hold on;
                plot(B.z.time, B.z.data, 'w'); hold on;
                axis xy;
            else % dt is irregular
                imagesc([], B.zR, D0'); colormap jet; hold on
                plot(B.z.data(B.pxs.time), 'w.'); hold on;
                axis xy;
            end
        end

    end
end % class