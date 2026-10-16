function parms = Calculate_cell_wv_parms(S, wv_fn, chmapJ, fs, options)

% parms = Calculate_cell_wv_parms
%
% Calculates a set of parameters for classifying cells:
%
% INPUTS
%    S = sd.S
%    wv_fn = fullfile(sd.ExpKeys.fd, strcat(sd.fn, '-wv.mat'))
%    fs = sampling frequency of the waveforms
%
% NOTE
%    requires user interactions
% 

arguments
    S (1,:) cell;
    wv_fn (1,:) cell;
    chmapJ (1,:) struct;
    fs (1,1) double = chmapJ.fs_raw;

    options.debug = true;

    options.broken_channels = ~chmapJ.connected;  % either a list or logicals of ~connected
    options.min_spikes = 10;
    options.spike_center_limit = [0.125 0.375]; % proportional range acceptable for spike_depth

    options.invert_if_necessary = true;

    options.long_isi_threshold = 2;  % used in DLS for MSP
end
set(0, 'DefaultTextInterpreter', 'none')

% build keys to workfrom
nC = numel(S);
assert(numel(wv_fn) == nC);
assert(isscalar(fs) & isfinite(fs));

% preallocate
parms.options = options; % for records

parms.wv = cell(nC,1);

parms.inverted = nan(nC,1);
parms.spike_slope = nan(nC,1);
parms.spike_width = nan(nC,1);
parms.spike_asymmetry = nan(nC,1);
parms.p2v_ratio = nan(nC,1);

parms.gmean_fr = nan(nC,1);    % geometric (+) mean
parms.gmedian_fr = nan(nC,1);  % geometric (+) median
parms.hmean_fr = nan(nC,1);    % harmonic (*) mean
parms.hmedian_fr = nan(nC,1);  % harmonic (*) median

parms.cv = nan(nC,1);
parms.cv2 = nan(nC,1);
parms.prop_isi_gt_2s = nan(nC,1);
parms.autocorr_return = nan(nC,1);
parms.acg_rise_time = nan(nC,1);

% for each wv, calculate parm
iC = 1;
while iC <= nC
    if length(S{iC}) < options.min_spikes, iC=iC+1; continue;end
    if ~exist(wv_fn{iC}, "file"), iC=iC+1; continue; end

    [~,wv_fn4titles] = fileparts(wv_fn{iC});

    % get waveform
    wv = load(wv_fn{iC});
    if isfield(wv, 'mean_wv'), wv = wv.mean_wv;
    elseif isfield(wv, 'Mean'), wv = wv.Mean;
    elseif isfield(wv, 'mWV'), wv = wv.mWV';
    elseif isfield(wv, 'WFData'), wv = wv.WFData';
    else, error('Unknown wv storage mechanism');
    end

    % === GET WAVEFORM wv0
    % wv0 will be nSamp x 1, inverted will be boolean

    wv_cleaned = Clean_waveforms(wv);
    [wv0, parms.inverted(iC)] = Find_singular_waveform(wv_cleaned);

    % === SPIKE SHAPE
    % changes spike_pre_samp, spike_post_samp, spike_depth_samp;

    spike_shape = Find_spike_shape(wv0);

    spike_pre = wv0(spike_shape.spike_pre_samp);
    spike_depth = wv0(spike_shape.spike_depth_samp);
    spike_post = wv0(spike_shape.spike_post_samp);

    parms.spike_slope(iC) = (spike_shape.spike_depth_samp - spike_shape.spike_pre_samp)/fs;
    parms.spike_width(iC) = (spike_shape.spike_post_samp - spike_shape.spike_depth_samp)/fs;
    parms.spike_asymmetry(iC) = log(spike_pre - spike_depth) - log(spike_post - spike_depth);
    parms.p2v_ratio(iC) = spike_depth/spike_post;  % historically called p2v because came from nlynx

    % == SPIKE TRAIN PARMS
    isi = diff(S{iC}.data); isi0 = isi(1:(end-1)); isi1 = isi(2:end);

    parms.gmean_fr(iC) = 1/mean(isi);
    parms.gmedian_fr(iC) = 1/median(isi);
    parms.hmean_fr(iC) = 1/exp(mean(log(isi)));
    parms.hmedian_fr(iC) = 1/exp(median(log(isi)));

    parms.cv(iC) = std(isi)/mean(isi);
    parms.cv2(iC) = mean((2*abs(isi1-isi0))./(isi1 + isi0));

    parms.prop_isi_gt_2s(iC) = mean(isi > options.long_isi_threshold);

    % autocorr: post spike suppression
    dt = 0.001; acg_nBins = 1000; % 1 s
    acg = SpikeCrossCorr(S{iC}, S{iC}, dt, acg_nBins);
    [~,ix0] = min(abs(acg.T)); ix0 = ix0+1;
    acg.T = acg.T(ix0:end);
    acg.D = acg.D(ix0:end);
    hamming_window = hamming(25); hamming_window = hamming_window/sum(hamming_window);
    acg.D = conv2(acg.D, hamming_window, 'same');

    f = find(diff(acg.D) < 0, 1, 'first');
    if ~isempty(f), parms.autocorr_return(iC) = acg.T(f); end


    % autocorr: buszaki fit
    % x0 = x_refract; kd, td = decay; kr, tr = rise; kb, tb = burst; fr = asymptote
    dt = 0.0005; acg_nBins = 0.05/dt;
    acg = SpikeCrossCorr(S{iC}, S{iC}, dt, acg_nBins);
    tzero = abs(acg.T) < 1.05 * dt;
    T = acg.T(~tzero);
    D = acg.D(~tzero);

    acg_fitEq = fittype(@(x0,kd,td,kr,tr,kb,tb,fr,x) ...
        max(kd*exp(-(x-x0)/td) - kr*exp(-(x-x0)/tr) + kb*exp(-(x-x0)/tb) + fr, 0), ...
        'independent', 'x', 'coefficients', {'x0','kd','td','kr','tr','kb','tb','fr'});
    acg_fit_start = [0,    100, 0.02,  10, 0.005,  50, 0.005, 10];
    acg_fit_LB =    [0,      0, 0.001,  0, 0.0001,  0, 0.0001, 0];
    acg_fit_UB =    [0.01, 500, 0.5,   15, 0.05,  10, 0.01, 50];

    [acg_fit, gof] = fit(abs(T), D, acg_fitEq, ...
        'StartPoint', acg_fit_start, ...
        'Lower', acg_fit_LB, ...
        'Upper', acg_fit_UB);

    parms.acg_rise_time(iC) = acg_fit.tr;

    % debug
    if options.debug
        DisplayCheck();
    end
    iC = iC +1;

end % for loop over cells

% CLEAN WAVEFORMS: nans out channels that are bad
% set up as a separate function in case we want to add other cleanings
    function wv = Clean_waveforms(wv)
        wv = detrend(wv')';
        wv(options.broken_channels,:) = nan;
    end

    function done_button = Add_DONE_button(done_text)
        function DoneSelected(~,~)
            done_button.Value = 1;
            done_button.BackgroundColor = [0.25 0 0];
            done_button.ForegroundColor = [1 0 0];
        end

        done_button = uicontrol(Style='togglebutton', String = done_text,  ...
            Units = "normalized", Position = [0.805 0.1 0.175 0.1], ...
            Callback = @DoneSelected, Visible=true, Value=false, ...
            FontSize = 14, BackgroundColor = [0 0 0], ForegroundColor=[0 1 1]);
    end

% FIND SINGULAR WAVEFORM: returns waveform for analysis
%   user selects "waveform for analysis".  starts with channel with largest peak, rejecting unconnected channels
    function [wv4a, inverted] = Find_singular_waveform(wv)

        clf;
        yscale = 1e6;

        % find deviation in each channel
        [nCh, nSamp] = size(wv);
        target_spike_center = floor(options.spike_center_limit(1) * nSamp):ceil(options.spike_center_limit(2) * nSamp);
        valley = min(wv(:,target_spike_center),[],2);
        peak = max(wv(:,target_spike_center),[],2);
        deviation = arrayfun(@max, valley, peak);
        [~,selected_wv] = max(deviation);

        % display and select
        function setLine(this_line)
            set(this_line, 'LineWidth', 2, 'Color', 'r');
        end
        function unsetLine(this_line)
            set(this_line, 'LineWidth', 1, 'Color', 'k');
        end
        function LineSelectHandle(this_line, ~, all_lines)
            unsetLine(all_lines);
            setLine(this_line);
            selected_wv = find(this_line == all_lines);
        end

        function EnlargeSelected(~,~)
            yscale = yscale * 2;
            redraw();
        end
        function ReduceSelected(~,~)
            yscale = yscale / 2;
            redraw();
        end
        function DoneSelected(~,~)
            done_button.Value = 1;
            done_button.BackgroundColor = [0.25 0 0];
            done_button.ForegroundColor = [1 0 0];
        end

        function redraw()
            hL = ShowWaveforms_by_channelmap(wv, chmapJ, yscale=yscale, ax = wv_ax);
            unsetLine(hL); setLine(hL(selected_wv));
            set(hL, 'ButtonDownFcn', {@LineSelectHandle, hL});
            title(sprintf('%d/%d: %s', iC, nC, wv_fn4titles));
            hT = xlabel('Click when done');
            set(hT, 'ButtonDownFcn', @DoneSelected);
            drawnow;
        end

        wv_ax = subplot(1,5,1:4);
        enlarge_button = uicontrol(Style='pushbutton', String = "+", ...
            Units = "normalized", Position = [0.85 0.6 0.1 0.1], ...
            Callback = @EnlargeSelected, Visible=true, FontSize=20);
        reduce_button = uicontrol(Style='pushbutton', String = "-",  ...
            Units = "normalized",Position = [0.85 0.5 0.1 0.1], ...
            Callback = @ReduceSelected, Visible=true, FontSize=20);

        redraw();
        done_button = Add_DONE_button('Next step');
        waitfor(done_button,'Value', true);

        if abs(valley(selected_wv)) >= abs(peak(selected_wv)) % largest is down
            wv4a = wv(selected_wv,:);
            inverted = false;
        else
            if options.invert_if_necessary
                wv4a = -wv(selected_wv,:);
                inverted = true;
            else
                wv4a = wv(selected_wv,:);
                inverted = false;
            end
        end
    end

% FIND SPIKE SHAPE: returns spike_pre_samp, spike_depth_samp, spike_post_samp
%   user can adjust
    function spike_shape = Find_spike_shape(wv0)

        nSamp = length(wv0);
        iSamps = 1:nSamp;
        dwv = [nan, diff(wv0)];

        [~,spike_depth_samp] = min(wv0);

        spike_pre_samp = find(dwv>0 & iSamps < spike_depth_samp, 1, 'last');
        if isempty(spike_pre_samp), spike_pre_samp = 1; end

        spike_post_samp = find(dwv<0 & iSamps > spike_depth_samp, 1, 'first');
        if isempty(spike_post_samp), spike_post_samp = length(wv0); end

        clf
        plot(1:length(wv0), wv0, 'color', 'k', 'LineWidth',2);
        hold on

        xpre = plot(spike_pre_samp * [1 1], ylim, 'color', 'b', 'LineStyle','--');
        draggable(xpre,'h');
        xdepth = plot(spike_depth_samp * [1 1], ylim, 'color', 'm', 'LineStyle','-');
        draggable(xdepth,  'h');
        xpost = plot(spike_post_samp * [1 1], ylim, 'color', 'r', 'LineStyle','--');
        draggable(xpost, 'h');

        title('b:=pre, m|=depth, r:=post');

        done_button = Add_DONE_button('Next step');
        waitfor(done_button,'Value', true);

        spike_shape.spike_pre_samp = max(1, min(nSamp, round(xpre.XData(1))));
        spike_shape.spike_depth_samp =  max(1, min(nSamp, round(xdepth.XData(1))));
        spike_shape.spike_post_samp =  max(1, min(nSamp, round(xpost.XData(1))));
    end

    function DisplayCheck
        clf;

        tiledlayout(2,2);
        nexttile
        plot(1:length(wv0), wv0, 'k', 'LineWidth',2);
        xline(spike_shape.spike_pre_samp, 'Color', 'b', 'LineStyle', '--', Label='pre');
        xline(spike_shape.spike_depth_samp, 'Color', 'm', 'LineStyle','-', Label='depth');
        xline(spike_shape.spike_post_samp, 'Color','r', 'LineStyle','--', Label='post');

        nexttile;
        plot(acg.T, acg.D, acg.T, acg_fit(abs(acg.T)));
        ylim([min(acg_fit(abs(acg.T))) max(acg_fit(abs(acg.T)))]);

        nexttile
        histogram(1./isi,  'FaceColor', 'c'); xlim([0 100]);
        xline(parms.gmean_fr(iC), 'LineStyle', '-', 'color', 'r', 'LineWidth', 2, Label='mean(FR)');
        xline(parms.gmedian_fr(iC), 'LineStyle', ':', 'color', 'r', 'LineWidth', 2, Label='median(FR)');
        xlabel('FR');
        title(sprintf('cv=%.2f', parms.cv(iC)));

        nexttile
        histogram(log(1./isi), 'FaceColor', 'c');
        xline(log(parms.hmean_fr(iC)), 'LineStyle', '-', 'color', 'r', 'LineWidth', 2, Label='mean(FR)');
        xline(log(parms.hmedian_fr(iC)), 'LineStyle', ':', 'color', 'r', 'LineWidth', 2,Label='median(FR)');
        xlabel('log(FR)');
        title(sprintf('cv2 = %.2f', parms.cv2(iC)));

        sgtitle(sprintf('%d/%d: %s', iC, nC, wv_fn4titles));
        done_button = Add_DONE_button('Next cell');

        function stepback(~,~)
            iC = iC-1;
            set(done_button, 'Value', true);
        end
        uicontrol(Style='togglebutton', String = "REDO",  ...
            Units = "normalized", Position = [0.805 0.2 0.175 0.1], ...
            Callback = @stepback, Visible=true, Value=false, ...
            FontSize = 14, BackgroundColor = [0 0 0], ForegroundColor=[1 1 0]);

        waitfor(done_button,'Value', true);
    end

end
