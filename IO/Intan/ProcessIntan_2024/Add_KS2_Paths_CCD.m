function Add_KS2_Paths_CCD()

    % Codepath
    base_path = 'C:\Users\damph003\Documents\Projects\ADRLAB_pyCodeset\neuralProcessing\kiloSort\MATLAB Code';
    kilosort_path = fullfile(base_path, 'Kilosort-2.0-master');
    numpy_path = fullfile(base_path, 'npy-matlab-master');

    % Add the Matlab paths that need to be set for the current user.
    addpath(genpath(kilosort_path)); % path to kilosort folder
    addpath(numpy_path); % for converting to Phy
    
end
