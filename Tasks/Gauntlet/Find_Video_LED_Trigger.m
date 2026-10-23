function [triggers, TL] = FindVideoLEDTrigger(fn, options)

arguments
    fn (1,1) string

    options.mask = [130 580 5 5];
    options.color = [1 0 0];
    options.frames = [-inf inf];
    options.times = [-inf inf];

    options.z_threshold = 2;
    options.min_ITI = 1;

    options.debug = false;
end

assert(exist(fn, "file"));

V = VideoReader(fn);
T = nan(V.NumFrames,1);
L = nan(V.NumFrames,1);

x0 = options.mask(1); y0 = options.mask(2); dx = options.mask(3); dy = options.mask(4);
mask = zeros(V.Height, V.Width);
mask(y0:(y0+dy), x0:(x0+dx)) = 1;
mask = repmat(mask, [1 1 3]);

mask = uint8(mask .* reshape(options.color, 1, 1, 3));

f_start = max([1, options.frames(1), round(options.times(1) * V.FrameRate) + 1]);
f_end = min([V.NumFrames, options.frames(2), round(options.times(2) * V.FrameRate) + 1]);

hW = waitbar(0, strrep(fn, "_", "-"));
for iFrame = f_start:f_end
    waitbar((iFrame - f_start) / (f_end-f_start));
    F = V.read(iFrame);
    if options.debug
        figure(1); imshow(F);
        title(num2str(iFrame));
    end

    F = F .* mask;
    T(iFrame) = V.CurrentTime;
    L(iFrame) = sum(F(:));    
    if options.debug
        figure(2); imshow(F);
        title(sprintf("%.2f: %.0f", T(iFrame), L(iFrame)));
    end
end

k = ~isnan(T);
T = T(k); L = L(k);
TL = tsd(T,L);

triggers = find(zscore(L) > options.z_threshold);
keep = find(diff(T(triggers)) > options.min_ITI);
triggers = [triggers(1); triggers(keep+1)];
triggers = T(triggers);

if options.debug
    plot(T,L);
    xline(triggers);
end

delete(hW);

delete(V);