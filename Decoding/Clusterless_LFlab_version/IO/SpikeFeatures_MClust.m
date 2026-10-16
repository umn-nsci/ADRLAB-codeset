function feature_data = SpikeFeatures_MClust(times, waveforms, features)
% Builds an array of spike features from the waveform data
% A simple wrapper for MClust's feature extraction functions
%
%   times:     An array of integer spike times
%   waveforms: An array of spike waveforms
%   features:  A cell array of features to extract
% 
% Returns an array of spike features

% MClust inputs
V = tsd(times, waveforms);  % TSD of spike waveforms
ch_v = true(1, size(waveforms, 2)); % channel_validity

feature_data = [];

if ~exist('feature_Energy', 'file')
    warning('Feature extraction function `feature_Energy` could not be found. Is MClust installed on your Matlab path?');
end

if any(ismember(features, 'Energy'))
    [tf, ~, ~] = feature_Energy(V, ch_v); 
    feature_data = [feature_data, tf];
end
if any(ismember(features, 'EnergyD1'))
    [tf, ~, ~] = feature_EnergyD1(V, ch_v);
    feature_data = [feature_data, tf];
end
if any(ismember('Peak',features))
    [tf, ~, ~] = feature_Peak(V, ch_v);
    feature_data = [feature_data, tf];
end
if any(ismember(features, 'Peak6to11'))
    [tf, ~, ~] = feature_Peak6to11(V, ch_v);
    feature_data = [feature_data, tf];
end
if any(ismember(features, 'PeakIndex'))
    [tf, ~, ~] = feature_PeakIndex(V, ch_v);
    feature_data = [feature_data, tf];
end
if any(ismember(features, 'Valley'))
    [tf, ~, ~] = feature_Valley(V, ch_v);
    feature_data = [feature_data, tf];
end
if any(ismember(features, 'WaveletCoeffs')) 
    [tf, ~, ~] = feature_WaveletCoeffs(V, ch_v);
    feature_data = [feature_data, tf];
end
if any(ismember(features, 'WavePC1'))
    [tf, ~, ~] = feature_WavePC1(V, ch_v);
    feature_data = [feature_data, tf];
end

end