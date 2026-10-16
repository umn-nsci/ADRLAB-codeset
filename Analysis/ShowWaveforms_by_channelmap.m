function H = ShowWaveforms_by_channelmap(wv, chmapJ, options)

% H = ShowWaveforms(wv, chmapJ)
%
% INPUT
%    waveforms : nCh x nSamp
%    chmapJ : channelmap structure as read by ReRead_JSON_Channel_Map
%
% OUTPUT
%    handles to lines in order of waveform channels

arguments
    wv double;
    chmapJ (1,1) struct;

    options.color = 'b';
    options.broken_color = [0.25 0 0];
    options.xscale = 1;
    options.yscale = 1e6;

    options.broken_channels = ~chmapJ.connected;

    options.ax = [];
end

[nCh, nSamp] = size(wv);
assert(length(chmapJ.xcoords)==nCh);
assert(length(chmapJ.ycoords)==nCh);

if isempty(options.ax)
    figure; ax = axes();
else
    ax = options.ax;
    cla(ax);
end

T = (1:nSamp);
H = nan(nCh,1);

hold on
for iWV = 1:nCh
    x0 = chmapJ.xcoords(iWV); y0 = chmapJ.ycoords(iWV);
    H(iWV) = plot(ax, x0 + T * options.xscale, y0 + wv(iWV,:) * options.yscale);
    if options.broken_channels(iWV)
        set(H(iWV), 'Color', options.broken_color);
    else
        set(H(iWV), 'Color', options.color);
    end
end

end