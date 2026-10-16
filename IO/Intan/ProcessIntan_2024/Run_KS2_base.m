%function Run_KS2(ks_binary_fd, ks_data_file, config_fn, ks_channel_map)

save2mat = false;

%% OPS

ops.fproc = fullfile(ks_binary_fd, 'temp_wh.dat'); % proc file on a fast SSD
ops.chanMap = ks_channel_map;
ops.root = ks_binary_fd;
ops.fbinary = ks_data_file;

run(config_fn);

%% this block runs all the steps of the algorithm
fprintf('Looking for data inside %s \n', ks_binary_fd)

ops.fbinary = ks_data_file;

% KILOSORT V2: preprocess data to create temp_wh.dat
rez = preprocessDataSub(ops);

% KILOSORT V2: time-reordering as a function of drift
rez = clusterSingleBatches(rez);

% KILOSORT V2: saving here is a good idea, because the rest can be resumed after loading rez
save(fullfile(ks_binary_fd, 'rez.mat'), 'rez', '-v7.3');

% KILOSORT V2 main tracking and template matching algorithm
rez = learnAndSolve8b(rez);

% KILOSORT V2: remove double-counted spikes - solves issue in which individual
%           spikes are assigned to multiple templates.
% See issue 29: https://github.com/MouseLand/Kilosort2/issues/29
rez = remove_ks2_duplicate_spikes(rez);

% KILOSORT V2: final merges
rez = find_merges(rez, 1);

% KILOSORT V2: final splits by SVD
rez = splitAllClusters(rez, 1);

% KILOSORT V2: final splits by amplitudes
rez = splitAllClusters(rez, 0);

% KILOSORT V2: decide on cutoff
rez = set_cutoff(rez);

fprintf('found %d good units \n', sum(rez.good>0))

% KILOSORT V2: write to Phy
fprintf('Saving results to Phy  \n')
rezToPhy(rez, ks_binary_fd);

%% if you want to save the results to a Matlab file...
if save2mat

% discard features in final rez file (too slow to save)
rez.cProj = [];
rez.cProjPC = [];

% final time sorting of spikes, for apps that use st3 directly
[~, isort]   = sortrows(rez.st3);
rez.st3      = rez.st3(isort, :);

% Ensure all GPU arrays are transferred to CPU side before saving to .mat
rez_fields = fieldnames(rez);
for i = 1:numel(rez_fields)
    field_name = rez_fields{i};
    if(isa(rez.(field_name), 'gpuArray'))
        rez.(field_name) = gather(rez.(field_name));
    end
end

% save final results as rez2
 fprintf('Saving final results in rez2  \n')
fname = fullfile(rootZ, 'rez2.mat');
 save(fname, 'rez', '-v7.3');

end