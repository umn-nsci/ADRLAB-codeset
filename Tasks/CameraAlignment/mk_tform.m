function [tform, imagePoints, worldPoints] = mk_tform(camParams, trackImage, imgPoints, worldPoints)
%
% Use cameraParameters object (obtained from mk_cameraParams) and track
% track image to estimate extrinsic properties of the camera. For best
% results, select at least 4 image points of the maze and enter real world
% coordinates.
%
% USAGE:
% If you have cameraParameters and the track image 
%     [tform, imgP, worldP] = mk_tform(camParams, trackImage);
% 
% If you have cameraParameters and image points and world points (from
% previously calculating it...)
%     [tform, imgP, worldP] = mk_tform(camParams, [], imgPoints,
%     worldPoints);
%
% CMG 2/25/2025

arguments
    camParams (1,1) cameraParameters
    trackImage = [];
    imgPoints = [];
    worldPoints = [];
end

%% Assertions
if ~isempty(trackImage)
    assert(isequal(camParams.Intrinsics.ImageSize, size(trackImage)))
end
if ~isempty(imgPoints)
    % don't provide image points if you will not also provide world points
    assert(isequal(size(imgPoints), size(worldPoints)));
end

if all([isempty(trackImage), isempty(imgPoints), isempty(worldPoints)])
    error('Enter at least a track image or corresponding set of image and world points\n');
end


%% Enter real world points for image points
if isempty(imgPoints)
    h = figure; imshow(trackImage);
    fprintf('Select image coordinates. Press backspace to remove and enter to finish\n');
    [xi,yi] = getpts(h);
    close(h);
else
    xi = imgPoints(:,1);
    yi = imgPoints(:,2);
end

imagePoints = [xi,yi];

if isempty(worldPoints)
    nPoints = length(xi);
    worldPoints = nan(nPoints,2);

    for iPoint = 1:nPoints

        h = figure; imshow(trackImage);
        hold on;
        plot(xi(iPoint), yi(iPoint), 'r*', 'markersize', 20);
        coord = input('Enter world coordinate for red star as [x, y]: ');
        worldPoints(iPoint,:) = coord;
    end
    close(h)
end

tform = estimateExtrinsics(imagePoints, worldPoints, camParams.Intrinsics);

fprintf('Camera Extrinsics estimated!\n');

