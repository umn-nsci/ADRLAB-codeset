function g = fit_oscillations(F, rp, mu, sigma, options)

% g = fit_oscillations(F, rp, mu, options)
% 
%  fits the equation b + Sum_i amp_i * exp(-((F - mu_i)/sigma_i)^2)
%
% INPUTS
%   F = frequencies (generally 1:300)
%   rp = residual power (from fooof_struct)
%   mu = list of centers
%   sigma = list of stddevs (if empty, will fit automatically), default = empty
%
% OUTPUTS
%   g.b = baseline
%   g.gauss = structarray of amp, mu, sigma
%   g.gof = goodness of fit from fit
%
% OPTIONS
%   exclude_line_noise (double) excludes frequencies within ## of 60:60:end (default=1)
%   max_percent_mu_shift = 0.1 : if 0 then mu is set, otherwise, mu can shift by up to %
%   debug - shows equation to fit and a display panel
%  
% uses MATLAB fit function
% 
% ADR 2025 08

arguments
    F
    rp
    mu
    sigma = []
    
    options.exclude_line_noise = 1;
    options.debug = true;
    options.max_percent_mu_shift = 0.1;
    options.min_sigma = 1;
    options.max_sigma = inf;
end

nG = length(mu);
assert(nG < 8);
assert(isempty(sigma) || numel(sigma)==numel(mu));

% expression to fit

  % baseline
  xpr2fit = sprintf('b + ');
  start_point = 0;  lower_bounds = -inf; upper_bounds = inf;

  for iG = 1:nG
      
      % amplitude
      xpr2fit = sprintf('%s + g%d_amp', xpr2fit, iG);
      start_point = cat(2, start_point, 0);
      lower_bounds = cat(2, lower_bounds, 0);
      upper_bounds = cat(2, upper_bounds, inf);
      
      % mu
      if options.max_percent_mu_shift > 0  % mu can shift
          xpr2fit = sprintf('%s + exp(-((x - g%d_mu)', xpr2fit, iG);
          start_point = cat(2, start_point, mu(iG));
          lower_bounds = cat(2, lower_bounds, mu(iG) - options.max_percent_mu_shift * mu(iG));
          upper_bounds = cat(2, upper_bounds, mu(iG) + options.max_percent_mu_shift * mu(iG));
      else % mu is set
          xpr2fit = sprintf('%s + exp(-((x - %.2f)', xpr2fit, mu(iG));
      end
      
      % sigma
      if isempty(sigma) % fitting sigma too
          xpr2fit = sprintf('%s /g%d_sigma)^2)', xpr2fit, iG);
          start_point = cat(2, start_point, mu(iG)/10);
          lower_bounds = cat(2, lower_bounds, options.min_sigma);
          upper_bounds = cat(2, upper_bounds, options.max_sigma);
      else % sigma set
          xpr2fit = sprintf('%s /%.2f)%2)', xpr2fit, sigma(iG));
      end
  end
if options.debug
    fprintf("%s\n", xpr2fit);
end

% exclude line noise
if options.exclude_line_noise > 0
    F0 = 60:60:F(end);
    xcl = [];
    for iLN = 1:length(F0)
        xcl = cat(1, xcl, find(F >= F0(iLN) - options.exclude_line_noise & F <= F0(iLN) + options.exclude_line_noise));
    end
    xcl = sort(xcl(:)); 
    xcl = unique(xcl); 
else
    xcl = [];
end

% go!
func2fit = fittype(xpr2fit);
fo = fitoptions('gauss2');
fo.Exclude = xcl;
fo.StartPoint = start_point;
fo.Lower = lower_bounds;
fo.Upper = upper_bounds;

[g0, gof] = fit(F, rp, func2fit, fo);

% package it up
g.gof = gof;
g.b = g0.b;
cg = coeffvalues(g0);
for iG = nG:-1:1
    g.gauss(iG).amp = cg(strcmp(sprintf('g%d_amp', iG), coeffnames(g0)));
    if options.max_percent_mu_shift > 0
        g.gauss(iG).mu = cg(strcmp(sprintf('g%d_mu', iG), coeffnames(g0)));
    else
        g.gauss(iG).mu = mu(iG);
    end
    if isempty(sigma)
        g.gauss(iG).sigma = cg(strcmp(sprintf('g%d_sigma', iG), coeffnames(g0)));
    else
        g.gauss(iG).sigma = sigma(iG);
    end
end

g.expression = xpr2fit;

msg = {sprintf('%.2f', g.b)};
for iG = 1:nG
    msg = cat(2, msg, sprintf('+ %.2f + exp(((x - %.2f) / %.2f)^2', g.gauss(iG).amp, g.gauss(iG).mu, g.gauss(iG).sigma));
end
g.output_fit = strjoin(msg);

if options.debug
    rp(xcl) = nan;    
    plot(F, rp, 'k', F, g0(F), 'm', [g.gauss.mu], g0([g.gauss.mu]), 'ro');
    
    text(min(xlim) + 0.1 * sum(xlim), max(ylim), msg, ...
        'interpreter', 'none', ...
        'HorizontalAlignment', 'left', 'VerticalAlignment', 'top', ...
        'FontSize', 16);
    
    text(min(xlim) + 0.95 * sum(xlim), max(ylim), formattedDisplayText(g.gof), ...
        'interpreter', 'none', ...
        'HorizontalAlignment', 'right', 'VerticalAlignment', 'top', ...
        'FontSize', 16, 'color', 'b');   
end