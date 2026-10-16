function cameraParams = mk_cameraParams(options)
% Use ADRLAB_Video or images captured by RR cameras to estimate intrinsic
% properties of the camera, such as focal length, principal point, and
% radial distortion.
%
% CMG 2/25/2025

arguments
    options.imageFN = [];
    options.fd_out {isFolder} = pwd;
    options.num_calibration_images = 5;
    options.squareSize = 4.65;
end

%% Validate imageFn
if ~isempty(options.imageFN)
    assert(all(isfile(options.imageFN)))
end

%% Step 1: Define Calibration Images
fprintf('STEP 1: Define Calibration Images\n')
if isempty(options.imageFN)
    fprintf('\tNo images provided... prepare to take %d pictures with checkerboard\n', ...
        options.num_calibration_images);
    msg = input('Are you ready? [y/n]: ', 's');
    if strcmp(msg, 'n')
        fprintf('Aborting...\n')
        return;
    end

    fprintf('\tSetting up camera...\n\n')
    ADRLAB_Video.ResetCamera;
    V = ADRLAB_Video;
    V.InitializeCamera;
    imageFN = cell(options.num_calibration_images, 1);
    collectingImages = true;
    i_pic = 1;

    while collectingImages
        fprintf('\tPlace board on track, press any key when ready\n');
        pause;
        im = V.GetFrame;
        clf;
        imshow(im);
        msg = input('type y to accept this image or n to retake: ', 's');
        if strcmp(msg, 'y')
            fn = sprintf('calibration_image_%d.png', i_pic);
            imwrite(im, fn);
            imageFN{i_pic} = fn;
            i_pic = i_pic + 1;
        elseif strcmp(msg, 'n')
            fprintf('\timage rejected\n\n');
        else
            fprintf('\tResponse not recognized... rejecting image\n');
        end

        if i_pic > options.num_calibration_images
            fprintf('Calibration images taken!\n');
            collectingImages = false;
        end
    end

else
    imageFN = options.imageFN;
end

%% Step 2: 
fprintf('STEP 2: Detecting calibration pattern in images...');
   
detector = vision.calibration.monocular.CheckerboardDetector();
minCornerMetric = 0.150000;
[imagePoints, imagesUsed] = detectPatternPoints(detector, imageFN, ...
    'MinCornerMetric', minCornerMetric);

[imagePoints, boardSize] = detectCheckerboardPoints(imageFN);

imageFN = imageFN(imagesUsed);
% Read the first image to obtain image size
originalImage = imread(imageFN{1});
[mrows, ncols, ~] = size(originalImage); fprintf('done!\n');

%% Step 3: Generate world coordinates for planar pattern
fprintf('Step 3: Generating world coordinates...');
worldPoints = generateWorldPoints(detector, 'SquareSize', options.squareSize);
fprintf('done!\n');

%% Step 4: Calibrate the Camera
fprintf('STEP 4: Calibrate the camera...');

[cameraParams, imagesUsed, estimationErrors] = estimateCameraParameters(imagePoints, worldPoints, ...
    'EstimateSkew', false, 'EstimateTangentialDistortion', false, ...
    'NumRadialDistortionCoefficients', 2, 'WorldUnits', 'centimeters', ...
    'InitialIntrinsicMatrix', [], 'InitialRadialDistortion', [], ...
    'ImageSize', [mrows, ncols]);

fprintf('done!\n');

%% Visualize errors and pattern locations
h1 = figure; showReprojectionErrors(cameraParams);
h2 = figure; showExtrinsics(cameraParams, 'CameraCentric');
displayErrors(estimationErrors, cameraParams);
figure;
undistortedImage = undistortImage(originalImage, cameraParams);
subplot(1,2,1); imshow(originalImage); title('Original Image');
subplot(1,2,2); imshow(undistortedImage); title('Undistorted Image');

fprintf('cameraParameters object created. Saving to %s...', options.fd_out);
cameraParamsFn = fullfile(options.fd_out, 'cameraParams.mat');
save(cameraParamsFn, 'cameraParams');
fprintf('done!\n');
