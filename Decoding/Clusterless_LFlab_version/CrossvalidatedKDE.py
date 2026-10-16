""""Clusterless decoding command-line script using mlneuro's KDE

This is a generic application of mlneuro and is designed to be called by the CrossvalidatedKDE_Dir Matlab file.
This file may be copied and modified to support more complex decoding; CrossvalidatedKDE_Dir supports passing a different
script path. 
"""
import numpy as np
# import matplotlib.pyplot as plt

from sklearn.preprocessing import MinMaxScaler
from sklearn.pipeline import make_pipeline

from mlneuro.regression import BivariateKernelDensity
from mlneuro.multisignal import multi_to_single_signal
from mlneuro.preprocessing.signals import limit_time_range, remove_unlabeled_spikes, spike_stimulus, separate_signal_features
from mlneuro.preprocessing.stimulus import smooth_stimulus, stimulus_gradient_mask
from mlneuro.filtering import filter_at, TemporalSmoothedFilter
from mlneuro.utils.visuals import n_subplot_grid
from mlneuro.utils.io import load_array_dict, save_array_dict
from mlneuro.crossvalidation import generate_crossvalidator, cross_val_predict
from mlneuro.common.bins import bin_edges_from_data, bin_centers_from_edges, linearized_bin_grid, reshape_binned

# Options

import argparse

parser = argparse.ArgumentParser(description='Run mlneuro KDE on RedishLab data.')
parser.add_argument('stimulus_path',type=str, help='The stimulus data file location')
parser.add_argument('spike_path',type=str, help='The spike data file location')
parser.add_argument('results_path',type=str, help='The file location to save results to')
parser.add_argument('-temporal_res', type=float, default=0.05, help='The temporal resolution to filter at')
parser.add_argument('-spatial_res', type=int, default=5, help='The number of bins to use per dimension')
parser.add_argument('-folds', type=int, default=3, help='The number of crossvalidation folds')
parser.add_argument('-ignore_stype', type=str, default='', help='A type of sensor to ignore (do not load data')
parser.add_argument('--plots', dest='display_plots', action='store_true', help='Plot the data when complete')
parser.add_argument('--gpu', dest='use_gpu', action='store_true', help='Attempt to use the GPU for computations')
parser.add_argument('--nofilter', dest='apply_filter', action='store_false', help='Do not filter the data, return raw spike results')
parser.add_argument('--unlabeled', dest='keep_unlabeled', action='store_true', help='Run a mixed decoding including unlabled spikes')
parser.add_argument('--notrainmask', dest='use_training_mask', action='store_false', help='Do not create a training mask')
args = parser.parse_args()

# Load data
stimulus = load_array_dict(args.stimulus_path)
signals = load_array_dict(args.spike_path)

# Clean up stimulus data
stimulus_times = np.array(stimulus['time']).T.squeeze()
stimulus_data = np.array(stimulus['data']).T
stimulus_data = smooth_stimulus(stimulus_times, stimulus_data)

Ts, Xs, IDs = [], [], []
for s in signals:
    if s == 'metadata' or s == '#refs#':
        continue   # Only get sensors

    if len(args.ignore_stype) > 0 and args.ignore_stype.lower() in s.lower():
        print('Skipping sensor {}'.format(s))
        continue

    Ts.append(np.array(signals[s]['time']).T.squeeze())
    Xs.append(np.array(signals[s]['data']).T)

    if 'metadata' in signals[s] and 'cell_ids' in signals[s]['metadata']:
        IDs.append(np.array(signals[s]['metadata']['cell_ids']).T.squeeze())

ys = spike_stimulus(Ts, stimulus_times, stimulus_data)

# Remove bad spikes
if len(IDs) > 0 and not args.keep_unlabeled:
    Ts, _, (Xs, ys) = remove_unlabeled_spikes(Ts, IDs, Xs, ys)

# Separate signal features
# Note, this function will scale the data by default before adding the constant
Xs = separate_signal_features(Xs)

# Drop to a single signal
T, (X, y) = multi_to_single_signal(Ts, Xs, ys)

# Create a mask for the training subset when the stimulus is moving quickly (running)
y_train_mask = stimulus_gradient_mask(T, y, min_g=5, max_g=300) if args.use_training_mask else None

# Calculate bin edges independent of signal
ybin_edges, ybin_counts = bin_edges_from_data(stimulus_data, args.spatial_res)

# Construct the KDE
estimator = BivariateKernelDensity(n_neighbors=30, bandwidth_X=0.13, bandwidth_y=12, ybins=ybin_edges, 
                                    tree_backend='auto' if args.use_gpu else 'ball', n_jobs=-1)

# Create a cross-validator object
cv = generate_crossvalidator(estimator, X, y, training_mask=y_train_mask, n_splits=args.folds)

# Run the prediction cross-validated (method='predict_proba' by default)
y_pred = cross_val_predict(estimator, X, y, cv=cv, n_jobs=1, method='predict_proba')

# Filter the predictions.
# Note that the stimulus (y) is also passed so that we can get the stimulus
#   sampled at the same times for comparison
filt = TemporalSmoothedFilter(bandwidth_T=2.5*args.temporal_res, std_deviation=5, n_jobs=-1)
T_pred, (y_pred, y_test) = filter_at(filt, args.temporal_res, T, y_pred, y)

# Normalize to a probability distribution since the smoothing may have disrupted it
y_pred /= np.sum(y_pred, axis=1)[:, np.newaxis]

# Calculate the max-predicted bin
ybin_centers = bin_centers_from_edges(ybin_edges)
ybin_grid = linearized_bin_grid(ybin_centers)
y_predicted = ybin_grid[np.argmax(y_pred, axis=1)]

# Output
if args.display_plots:
    fig, axes = n_subplot_grid(y_predicted.shape[1], max_horizontal=1, figsize=(10,8))
    for dim, ax in enumerate(axes):
        ax.plot(T_pred, y_test[:, dim])
        ax.plot(T_pred, y_predicted[:, dim])
        if PLOT_X_RANGE is not None: ax.set_xlim(PLOT_X_RANGE)
        ax.set_title('y test (blue) vs predicted (orange) dim={}'.format(dim))

    fig.show()

    plt.figure()
    plt.imshow(y_pred[50,:].reshape(args.spatial_res, args.spatial_res))
    plt.title('Example binned probability estimate')
    plt.show()

save_array_dict(args.results_path, 
    {'times': T_pred, 'estimates': reshape_binned(y_pred, ybin_counts), 'max_estimate': y_predicted, 'bin_centers': ybin_centers, 'test_stimulus': y_test},
    save_type='mat')
