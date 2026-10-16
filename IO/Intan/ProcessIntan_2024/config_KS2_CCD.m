% Constants that are used to determine some parameters
TemplateMultiplier = 8;

% Relative positions of important files and folders
assert(isfield(ops, 'fbinary'));
assert(isfield(ops, 'root'));
assert(isfield(ops, 'fproc'));
assert(isfield(ops, 'chanMap'));

% Read the channel map to get some of the parameters
% Used to determine the parameters of ops.fs, ops.NchanTot, ops.Nchan
chanMap = load(ops.chanMap);

% number of channels and the time range
ops.trange = [0 Inf];
ops.NchanTOT = length(chanMap.connected);
ops.Nchan = sum(chanMap.connected > 0);

% sample rate
ops.fs = double(chanMap.fs);

% frequency for high pass filtering (500)
ops.fshigh = 500;
ops.fslow = 8000;

% threshold on projections (like in Kilosort1, can be different for last pass like [10 4])
ops.Th = [8 4];

% how important is the amplitude penalty (like in Kilosort1, 0 means not used, 10 is average, 50 is a git stlot) 
ops.lam = 20; %[10 40 40]

% splitting a cluster at the end requires at least this much isolation for each sub-cluster (max = 1)
ops.AUCsplit = 0.9; 

% minimum spike rate (Hz), if a cluster falls below this for too long it gets removed
ops.minFR = 1/50; 
ops.minfr_goodchannels = 0; 

% number of samples to average over (annealed from first to second value) 
ops.momentum = [20 400]; 

% spatial constant in um for computing residual variance of spike
ops.sigmaMask = 30; 

% threshold crossings for pre-clustering (in PCA projection space)
ops.ThPre = 8; 

%% danger, changing these settings can lead to fatal errors
% options for determining PCs
ops.spkTh           = -6;      % spike threshold in standard deviations (-6)
ops.reorder         = 0;       % whether to reorder batches for drift correction. 
ops.nskip           = 25;  % how many batches to skip for determining spike PCs

ops.GPU                 = 1; % has to be 1, no CPU version yet, sorry
% ops.Nfilt               = ops.Nchan*TemplateMultiplier - mod(ops.Nchan*TemplateMultiplier, 32);  % max number of clusters
ops.nfilt_factor        = 4; % max number of clusters per good channel (even temporary ones)
ops.ntbuff              = 64;    % samples of symmetrical buffer for whitening and spike detection
ops.NT                  = 32*1024 + ops.ntbuff; % must be multiple of 32 + ntbuff. This is the batch size (try decreasing if out of memory). 
ops.whiteningRange      = min([32 ops.Nchan]); % number of channels to use for whitening each channel
ops.nSkipCov            = 25; % compute whitening matrix from every N-th batch
ops.scaleproc           = 200;   % int16 scaling of whitened data
ops.nPCs                = 3; % how many PCs to project the spikes into
ops.useRAM              = 0; % not yet available