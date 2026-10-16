function rgb = imagesc_by_channel(D, ColorChannel, options)

% imagesc_by_channel(D, ch, options)
%
% D = cell array of images
% ch = cell array of colors

arguments
    D {cell}
    ColorChannel {cell};

    options.xscale = [];
    options.yscale = [];
end

% check D and Channels match
assert(numel(D)==numel(ColorChannel));
nD = numel(D);

% check D is all same size
checksize = @(a)all(size(D{1})==size(a));
assert(all(cellfun(checksize, D)));
    
% get channels if they are strings
for iCh = 1:nD
    if ischar(ColorChannel{iCh}) || isstring(ColorChannel{iCh})
        switch ColorChannel{iCh}
            case "r", ColorChannel{iCh} = [1 0 0];
            case "g", ColorChannel{iCh} = [0 1 0];
            case "b", ColorChannel{iCh} = [0 0 1];
            case "c", ColorChannel{iCh} = [0 1 1];
            case "m", ColorChannel{iCh} = [1 0 1];
            case "y", ColorChannel{iCh} = [1 1 0];
            otherwise, error("Unknown color channel %s\n", ColorChannel{iCh});
        end
    end
    assert(numel(ColorChannel{iCh})==3);
    ColorChannel{iCh} = logical(ColorChannel{iCh});
end

% build rgb matrix
[nX, nY] = size(D{1});
rgb = zeros(nX,nY,3);
for iD = 1:nD
    D0 = D{iD};
    D0(isnan(D0)) = 0;
    rgb(:,:,ColorChannel{iD}) = rgb(:,:,ColorChannel{iD}) + D0;
end

if nargout == 0
    imagesc(options.xscale, options.yscale, rgb);
end
