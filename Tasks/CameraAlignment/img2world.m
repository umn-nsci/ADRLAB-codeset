function vtConverted = img2world(vt, cameraParams, tform, options)
%  Use cameraParameters object and rigidtform3d object to convert position
%  data from image coordinates to real world coordinates
%
% CMG 2/25/2025

arguments
    vt {struct}
    cameraParams cameraParameters
    tform rigidtform3d
    options.cleanPos = true
    options.showFig = false;
end

%% assertions
assert(isa(vt.x, 'tsd') & isa(vt.y, 'tsd'));

%% clean position data
if options.cleanPos
    x = vt.x;
    y = vt.y;
    x_d = fillmissing(x.data, 'linear');
    y_d = fillmissing(y.data, 'linear');
else
    x_d = vt.x.data;
    y_d = vt.y.data;
end

%% Transform data

pos = img2world2d([x_d, y_d], tform, cameraParams.Intrinsics);

if options.showFig
    clf;
    subplot(1,2,1)
    plot(x_d, y_d, '.'); title('image coordinates'); daspect([1 1 1]);
    axis ij; % because image coordinates
    
    subplot(1,2,2)
    plot(pos(:,1), pos(:,2), '.'); title('world coordinates'); daspect([1 1 1]);
end

vtConverted.x = tsd(vt.x.time, pos(:,1));
vtConverted.y = tsd(vt.y.time, pos(:,2));
