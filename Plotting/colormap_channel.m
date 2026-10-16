function cmap = colormap_channel(channel, nSteps, options)

% cmap = colormap_channel(channel, nSteps, options)
%
% options.reversed = false;

arguments
    channel = [0 1 1];
    nSteps = 256;
    options.reversed = false;
end

cmap = ((1:nSteps)' * channel)/nSteps;

if options.reversed
    cmap = cmap(end:-1:1,:);
end
end