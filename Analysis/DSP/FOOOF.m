function [fooof_struct] = FOOOF(p, F, options)

% [output] = FOOOF(p, F, options)
%
% Implements FOOOF analysis from donoghue et al 2020
% https://pubmed.ncbi.nlm.nih.gov/33230329/
%
% Note this works entirely within semilog space (log(p), but F)
%
% INPUTS
%    p = nF x 1 psd
%    F = nF x 1 frequencies
% OUTPUTS
%    fooof_struct.asynch = polyfit coefficients for 1/f noise
%    fooof_struct.knee = initial flat portion
%    fooof_struct.line_noise =
%    fooof_struct.oscillations = structure array of oscillations
%            each element has mu (center), sigma (spread), amp (amplitude)
%    fooof_struct.residual = unexplained portion
%    fooof_struct.residual_nog = unexplained portion without the oscillations
%
% OPTIONS
%    debug = displays steps to check
%
% ADR 2025 08

arguments
    p
    F
    
    options.debug = false;
    
    options.include_line_noise = true;
    options.include_oscillations = true;
    
    options.line_width_window = 1;
    options.oscillation_sigma_window = 1;
end

p = log(p);

% check to make sure inputs conform to expectations
assert(size(F,2) == 1, "F must be nF x 1.");
assert(all(size(p) == size(F)), "p and F must be the same size");
assert(all(diff(F) > 0), "F must be monotonically increasing");

    function debug_display(T)
        ax(1) = subplot(2,1,1);
        hold off
        [y,a] = calculate_prediction(F, p, fooof_struct);
        
        plot(F, p, 'k'); hold on;
        plot(F(a), y(a), 'b.');
        plot(F(~a), y(~a), 'r.');
        
        for iL = 1:length(fooof_struct.line_noise)
            mu = fooof_struct.line_noise(iL).freq;
            [w0, w1] = get_window(F, mu, options.line_width_window);
            plot(F(w0:w1), y(w0:w1), 'go');
        end
        
        for iG = 1:length(fooof_struct.oscillations)
            mu = fooof_struct.oscillations(iG).mu;
            sigma = fooof_struct.oscillations(iG).sigma;
            [w0, w1] = get_window(F, mu, options.oscillation_sigma_window * sigma);
            
            plot(w0:w1, y(w0:w1), 'mo');
            xline(mu, 'color', 'm');
        end
        stitle('%s : psd', T);
        legend('data','async', 'extra');
        
        ax(2) = subplot(2,1,2); hold on;
        plot(F, p-y);
        title('residual');
        h = get(ax(2), 'Children');
        legend(arrayfun(@(d) sprintf('cycle %d',d), 1:length(h), 'UniformOutput', false));
        
        linkaxes(ax, 'x');
        xlim([F(1) F(end)]);
    end

% initialize
fooof_struct.F = F;
fooof_struct.p = p;
fooof_struct.options = options;
fooof_struct.async = [0 0];
fooof_struct.knee = struct('pwr', 0, 'K0', 1, 'F0', 1);
fooof_struct.line_noise = [];
fooof_struct.oscillations = [];
fooof_struct.residual = p;

% GO  ============

% initial async and knee
[fooof_struct.async, fooof_struct.knee] = fit_async_and_knee(F, p, true(size(p)));
if options.debug, clf; debug_display('initial async'); pause; end

% async and knee correction
[~, to_fit, ~] = calculate_prediction(F, p, fooof_struct);
[fooof_struct.async, fooof_struct.knee] = fit_async_and_knee(F, p, to_fit);

% fit line noise
if options.include_line_noise
    fooof_struct.line_noise = fit_line_noise(F, p, fooof_struct);
    if options.debug, debug_display('line noise'); pause; end
end

% fit oscillations
if options.include_oscillations
    fooof_struct.oscillations = fit_oscillations(F, p, fooof_struct);
    if options.debug, debug_display('oscillations'); pause; end
end

% final async correction
[~, to_fit, ~] = calculate_prediction(F, p, fooof_struct);
[fooof_struct.async, fooof_struct.knee] = fit_async_and_knee(F, p, to_fit);
if options.debug, clf; debug_display('final map'); pause; end

% residual
[~, ~, fooof_struct.residual, fooof_struct.residual_nog] = calculate_prediction(F, p, fooof_struct);

end

% ====== get window
function [w0, w1] = get_window(F, mu, delta)
w0 = find(F >= mu - delta, 1, 'first');
w1 = find(F <= mu + delta, 1, 'last');
end

% ===== FIT ASYNC AND KNEE
function [async, knee, to_fit] = fit_async_and_knee(F, p, to_fit)
async = polyfit(log(F(to_fit)), p(to_fit), 1);
knee.pwr = p(1);
knee.K0 = find(polyval(async, log(F)) < p(1), 1, 'first');
knee.F0 = F(knee.K0);
end

% ===== FIT LINE NOISE
function line_noise = fit_line_noise(F, p, fooof_struct)
predicted_fit = calculate_prediction(F, p, fooof_struct);
residual2fit = p - predicted_fit;

freqs = 60:60:F(end); nFL = length(freqs);
for iFL = nFL:-1:1
    line_noise(iFL).freq = freqs(iFL);
    line_noise(iFL).amp = residual2fit(freqs(iFL));
    [w0, w1] = get_window(F, freqs(iFL), fooof_struct.options.line_width_window);
    line_noise(iFL).slope = 0.5 * ...
        ((residual2fit(freqs(iFL))-residual2fit(w0))/fooof_struct.options.line_width_window + ...
        (residual2fit(freqs(iFL))-residual2fit(w1))/fooof_struct.options.line_width_window );
end

end

% ===== FIT GAUSSIANS
function gauss_out = fit_oscillations(F, p, fooof_struct)
predicted_fit = calculate_prediction(F, p, fooof_struct);
residual2fit = p - predicted_fit;
residual2fit = max(residual2fit, zeros(size(residual2fit)));

% gaussians
for iG = 8:-1:1
    [g{iG}, gof{iG}] = fit(F, residual2fit, sprintf('gauss%d',iG));
end

adjr2 = cellfun(@(x)x.adjrsquare, gof);
[~,nG] = max(adjr2);
g2use = g{nG};

for jG = nG:-1:1
    gauss_out(jG).amp = g2use.(sprintf('a%d', jG));
    gauss_out(jG).mu = g2use.(sprintf('b%d', jG));
    gauss_out(jG).sigma = g2use.(sprintf('c%d', jG));
end
keep = [gauss_out.mu] < F(end) & [gauss_out.amp] > 0;
gauss_out = gauss_out(keep);

end

% ===== CALCULATE PREDICTION FROM FOOOF STRUCTURE
function [y, async2fit, residual, residual_nog] = calculate_prediction(F, p, fooof_struct)
y = nan(size(p));
async2fit = true(size(p));

% async
y(fooof_struct.knee.K0:end) = polyval(fooof_struct.async, log(F(fooof_struct.knee.K0:end)));

% knee
y(1:fooof_struct.knee.K0) = fooof_struct.knee.pwr;
async2fit(1:fooof_struct.knee.K0) = false;

% line noise
for iL = 1:length(fooof_struct.line_noise)
    mu = fooof_struct.line_noise(iL).freq;
    amp = fooof_struct.line_noise(iL).amp;
    slope = fooof_struct.line_noise(iL).slope;
    [w0, w1] = get_window(F, mu, fooof_struct.options.line_width_window);
    y(w0:w1) = y(w0:w1) + amp - slope .* abs(mu - F(w0:w1));
    
    async2fit(w0:w1) = false;
end

residual_nog = p - y;

% oscillations
for iG = 1:length(fooof_struct.oscillations)
    mu = fooof_struct.oscillations(iG).mu;
    sigma = fooof_struct.oscillations(iG).sigma;
    amp = fooof_struct.oscillations(iG).amp;
    y = y + amp * exp(-((F-mu)./sigma).^2);
    
    [w0, w1] = get_window(F, mu, fooof_struct.options.oscillation_sigma_window * sigma);
    async2fit(w0:w1) = false;
end

residual = p - y;
end


