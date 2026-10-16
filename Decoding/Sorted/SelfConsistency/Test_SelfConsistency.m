%function Test_SelfConsistency
% Tests the recursive bayesian decoding and self consistency functions
% by running them on simulated data at different timescales
%
% Jan 2018
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

% NOTE: the bayesian decoding doesn't seem to work well with >15-20 cells?
% you get a lot of Nans where numbers >0 should be and zeros elsewhere?

%% Settings
PLOTS = true;   %whether or not to show plots
Nbins = 100;    %number of stimulus bins
dt = 0.05;      %time bin duration (in seconds)
D_train = 600;  %training duration (in seconds)
D_test = 600;   %test duration (in seconds)
timescales = [1, 15, 40, -15, -40];
Nts = length(timescales); %number of timescales

% Cell settings
Ncells = 30;        %number of cells to simulate
maxFR_mean = 30;    %mean max firing rate of cells
field_std_mean = 10;%mean std dev of place field width

%longer track settings
%Nbins = 500;    %number of stimulus bins
%field_std_mean = 50;%mean std dev of place field width


%% Generate true tuning curves

% Mean place field center for each cell from uniform dist on [-Nbins/2 3*Nbins/2]
field_centers = rand(1,Ncells)*2*Nbins-Nbins/2;

% Place field std devs for each cell from poisson w/ lambda=loc_std_mean
field_stds = poissrnd(field_std_mean, [1,Ncells]);

% Max firing rates for each cell
maxFR = poissrnd(maxFR_mean, [1,Ncells]);

% Generate true tuning curves (gaussian w/ mu=field_centers, sig=field_stds)
true_TC = exp(-power(repmat((1:Nbins)', 1, Ncells)-field_centers, 2) ...
                ./ (2*power(field_stds, 2)));
true_TC = true_TC.*maxFR;

% Plot true tuning curves
if PLOTS
    figure()
    subplot(1,2,1)
    plot(true_TC-maxFR_mean*(1:Ncells).*repmat(ones(1,Ncells), Nbins, 1))
    title('True Tuning Curves')
    xlabel('Position')
    ylabel('Activity')
    ylim([-maxFR_mean*Ncells 0])
end


%% Generate training data (vt, Q, and TC)

% Tracking @ 1X - run from start to end of track continuously
% at speed of 1 spatial bin per time bin
X_train = mod(cumsum(poissrnd(1, [1, D_train/dt]))-1, Nbins)+1;
T_train = dt*(1:length(X_train));

% Simulate neural activity (Q matrix) assuming poisson spiking
Q_train = poissrnd(dt*true_TC(X_train,:));

% Compute tuning curves from simulated activity
TC_train = nan(Ncells, Nbins);
Occ = nan(Nbins,1);
for iB = 1:Nbins
    inds = (X_train==iB); %timesteps where rat was in bin iB
    Occ(iB) = dt*nnz(inds); %occupancy (in seconds) in this bin
    TC_train(:,iB) = sum(Q_train(inds,:))'; %num spikes in bin iB for each cell
end

% Plot simulated tuning curves
if PLOTS
    subplot(1,2,2)
    plot(TC_train'-max(TC_train(:))/2*(1:Ncells).*repmat(ones(1,Ncells), Nbins, 1))
    title('Simulated Tuning Curves')
    xlabel('Position')
    ylabel('Activity')
    ylim([-max(TC_train(:))/2*Ncells 0])
end


%% Test Bayesian decoding

% Generate Q ctsd
Q_train_ctsd = ctsd(dt, dt, Q_train);

% Generate TC struct
TC_train_struct.H = TC_train;
TC_train_struct.Occ = Occ;
TC_train_struct.min = [1];
TC_train_struct.max = [Nbins];
TC_train_struct.nBin = Nbins;
TC_train_struct.tStart = dt;
TC_train_struct.tEnd = D_train;

% Do the Bayesian decoding
B = BayesianDecoding(Q_train_ctsd, TC_train_struct);

% Plot the bayesian decoding w/ true position overlayed
figure()
%imagesc(B.pxs.range, 1:Nbins, B.pxs.D')
imagesc(B.pxs.range, 1:Nbins, B.pxs.D'./max(B.pxs.D,[],2)')
set(gca,'YDir','normal')
hold on
plot(B.pxs.range, X_train, 'r--', 'LineWidth', 2)


%% Generate test datasets (Q) at different timescales

Q_test = cell(Nts, 1); %cell array of Q-matrix for each test timescale

for iS = 1:Nts % for each timescale
    tts = timescales(iS); %this timescale
    if tts<0
        X = mod(cumsum(-poissrnd(-tts, [1, D_test/dt])), Nbins)+1; %tracking
    else
        X = mod(cumsum(poissrnd(tts, [1, D_test/dt])), Nbins)+1; %tracking
    end
    Q_test{iS} = poissrnd(dt*true_TC(X,:)); %simulate neural activity
    Q_test{iS} = ctsd(dt, dt, Q_test{iS}); %make cstd
end


%% Compute transition matrix from training tracking

% Build 1X transition matrix
Xc = {{tsd(T_train', X_train'), 1, Nbins, Nbins}};
R = TransitionMatrix(T_train, Xc); %transition matrix

% Build transition matrix for each model
tR = cell(Nts,1); %transition matrix for each model
for iM = 1:Nts %for each model
    tR{iM} = Timescale(R, timescales(iM)); %transition matrix for this model
end

%% Compute self-consistency of each model for each timescale

SCs = cell(Nts, 1);

for iS = 1:Nts %for each TRUE timescale
    B = BayesianDecoding(Q_test{iS}, TC_train_struct);
    Nt = length(B.pxs.T); %number of timepoints
    SCs{iS} = zeros(Nt, Nts); %store self consistencies of each model @ this timescale
    for iM = 1:Nts %for each model
        fprintf('Testing model with timescale %d on data at timescale %d\n', timescales(iM), timescales(iS))
        tB = BayesianDecoding_Recursive(B.pxs, Xc, tR{iM}); %recursive bayesian decoding w/ this timescale
        SCs{iS}(:,iM) = SelfConsistency(tB, Q_test{iS}, TC_train_struct); %self consistency at this timescale
    end
    SCs{iS} = tsd(tB.pxs.range, ExpNormalize(SCs{iS}));
end


%% Plot and look at model selection frequency

% Timescales as labels
tsStr = cell(Nts,1);
for iS = 1:Nts
    tsStr{iS} = num2str(timescales(iS));
end

% Plot timescale over time
%{
figure()
for iS = 1:Nts
    bar(SCs{iS}.data, 'stacked', 'BarWidth', 1);
    legend(tsStr)
    ylabel({'Explanatory power of model', '(Normalized)'})
    xlabel(['Time (' num2str(dt*1000) 'ms blocks'])
    title(['Self-consistency with TRUE timescale = ' num2str(tsStr{iS})])
    pause;
end
%}

% Generate confusion matrix
CM = nan(Nts);
for iS = 1:Nts
    [~, minds] = max(SCs{iS}.data, [], 2);
    mc = hist(minds, 1:Nts);
    mc = mc./sum(mc);
    CM(iS,:) = mc; %confusion matrix entries
end

% Plot selection frequency for each true timescale
%{
figure()
CM = nan(Nts);
for iS = 1:Nts
    subplot(Nts, 1, iS)
    bar(CM(iS,:));
    xticklabels(tsStr);
    ylabel({'Model selection frequency', ...
        ['True timescale = ' num2str(tsStr{iS})]})
end
%}

% Confusion matrix
figure()
imagesc(CM)
xticks(1:Nts)
yticks(1:Nts)
xticklabels(tsStr);
yticklabels(tsStr);
ylabel('TRUE timescale')
xlabel('Model timescale')
h = colorbar;
ylabel(h, 'Model selection frequency')
title('Confusion matrix for timescale simulations vs. models')
for iS = 1:Nts
    for iM = 1:Nts
        text(iS,iM,sprintf('%0.0f%%', 100*CM(iS,iM)), ...
            'HorizontalAlignment', 'center')
    end
end

% Transition matrixes
figure()
Nrows = ceil(sqrt(Nts));
for iS = 1:Nts
    subplot(Nrows, Nrows,iS)
    imagesc(tR{iS})
    title(['Trans mat @ TS=' tsStr{iS}])
end
    
