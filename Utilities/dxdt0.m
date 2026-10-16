function dx = dxdt0(x, options)
% dx = dxdt0(x,varargin)
% window = 1; % seconds
% postSmoothing = 0.5; % seconds --- 0 means don't
%
% simply takes a diff and then averages across long time windows
% 
% postSmoothing does a convolution of normalized ones(nPS/DT)
%
% ADR 2020
%
% ADR 2023: changed to handle gaps correctly

arguments
    x 
    options.window = []; % unused, but here for compatibility to dxdt;
    options.postSmoothing = 0; % seconds --- 0 means don't
end


dx = diff(x.data)./diff(x.time);

if options.postSmoothing
	nS = ceil(options.postSmoothing/x.dt());
	dx = conv2(dx,ones(nS)/nS,'same');
end
	
dx = tsd(x.range,[nan; dx]);


