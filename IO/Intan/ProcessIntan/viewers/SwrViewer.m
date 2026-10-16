function SwrViewer(varargin)
% Shows SWRs and Theta from Intan LFP data.
% 
% USAGE
%
%   SwrViewer;
%
%   OR
%
%   SwrViewer(InputDirectoryName);
%
% INPUT (optional)
%   InputDirectoryName - directory with .lfp files (default = current dir)
%
% OUTPUT
%   Plots sharp waves and info (power, number of swrs, etc), and theta
%
% May 2017
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities


%% Settings
ThreshStd = 4; % std devs above noise at which to detect SWRs
ThetaThStd = 1;% times median to detect theta
SwrLo = 150;   % sharp wave filter low-cut
SwrHi = 250;   % sharp wave filter high-cut
tbs = 0.05;    % if multiple SWRs w/i this many seconds, consider them one
minT = -0.02;  % seconds before SWR to get for SWR-triggered avg LFP plot
maxT = 0.1;    % seconds after SWR to get
LfpLo = 150;   % lowpass cutoff of LFP for SWR-triggered average plot
butO = 8;      % butterworth filter order
lastM = 10;    % plot at most the last <this many> minutes of a recording
pCol = 6;      % how many columns to use for plots
pRow = 4;      % how many rows to use for plots
ThLo = 6;      % theta-band lower bound frequency
ThHi = 11;     % theta-band upper bound frequency
PlotTheta = false; %whether or not to plot theta

%% Parse inputs
dirIn = pwd;
sensor = 'TT'; % assume we're using tetrodes if looking for SWRs
if length(varargin)==1 && ischar(varargin{1})
    dirIn = varargin{1};
elseif length(varargin)==2 && ischar(varargin{1}) && ischar(varargin{2})
    dirIn = varargin{1};
    sensor = varargin{2};
end


%% Load the LFPs
[L, T] = LoadIntanLfps(dirIn, sensor);
disp('Loading LFPs...')
Nc = size(L, 2); %number of channels
Ns = size(L, 1); %number of samples
fs = 1.0/mean(diff(T)); %sampling rate


%% Create filter
[Bb,Bc] = butter(butO,[SwrLo SwrHi]/(fs/2),'bandpass');


%% Filter each channel
disp('Filtering LFPs...')
Lf = zeros(size(L));
for iC = 1:Nc
    Lf(:,iC) = filtfilt(Bb, Bc, L(:,iC));
end


%% Get amplitude env for each channel
Ae = zeros(size(L));
for iC = 1:Nc
    Ae(:,iC) = abs(hilbert(Lf(:,iC)));
end


%% Get Thresholds
threshs = zeros(1, Nc); %for each channel individually
for iC = 1:Nc
    threshs(iC) = ThreshStd*median(Ae(:,iC))/0.6745;
end

%% Get times when SWRs are happening (on any channel)
disp('Detecting SWRs...')
thresh = ThreshStd*median(sum(Ae,2))/0.6745;
totSwrInds = sum(Ae,2)>thresh;


%% Number of SWRs and SWR power during SWRs
swrPower = zeros(1, Nc);
swrInds = cell(1, Nc);
for iC = 1:Nc
    swT = Ae(:,iC)>threshs(iC); %inds when SWRs are occurring
    swI = find([0; diff(swT)]>0); %inds where SWRs start
    swrInds{iC} = swI([-1e5; diff(swI)]>(tbs*fs)); %inds of independent SWs
    swrPower(iC) = mean(Ae(totSwrInds,iC)); %mean power during any SWR
end


%% Mean SWR-triggered LFP
disp('Plotting...')
figure()
inds = round(fs*minT):round(fs*maxT);
swrTA = zeros(length(inds), Nc); %SWR-triggered LFP average
[Bb,Bc] = butter(butO, LfpLo/(fs/2), 'low'); %lowpass
axs1 = nan(1, Nc);
for iC = 1:Nc
    % Get SWR-triggered LFP
    Llf = filtfilt(Bb, Bc, L(:,iC));
    sInds=swrInds{iC}(swrInds{iC}>inds(1) ...
        & swrInds{iC}<Ns-inds(end)); %w/i window
    for iS = 1:length(sInds) %for each SWR,
        swrTA(:,iC) = swrTA(:,iC) + Llf(sInds(iS)+inds); %add this LFP
    end
    swrTA(:,iC) = swrTA(:,iC) / length(sInds); %average
    
    % Plot
    axs1(iC) = subplot(pRow,pCol,iC);
    plot(inds/fs, swrTA(:,iC), 'b')
    hold on
    plot([0 0], [min(swrTA(:,iC)) max(swrTA(:,iC))], 'k--')
    title({sprintf('TT%0.2d', iC), ...
        sprintf('SwrPow: %0.1f', swrPower(iC))})
    ylim([-500 500])
end
xlabel('SWR-triggered Average LFP')
linkaxes(axs1, 'y')


%% Plot last 10 min on each channel
figure()
inds = round(max(1, Ns-lastM*60*fs)):Ns; %inds to plot
axs = nan(1, Nc);
for iC = 1:Nc
    axs(iC) = subplot(pRow,pCol,iC);
    plot(T(inds), L(inds,iC), 'b')
    hold on
    plot(T(inds), Ae(inds,iC), 'r')
    plot(T(swrInds{iC}(swrInds{iC}>inds(1))), 0, 'go')
    title({sprintf('TT%0.2d', iC), ...
        sprintf('SwrPow: %0.1f', swrPower(iC))})
end
linkaxes(axs, 'x')


%% Plot Theta power

% Filter each channel and get amp env
%[Bb,Bc] = butter(butO,[ThLo ThHi]/(fs/2),'bandpass'); %theta filter - this
    %doesn't work for some reason?  butter returns all zeros
[Blb, Blc] = butter(butO,ThHi/(fs/2),'low'); %theta filter
[Bhb, Bhc] = butter(butO,ThLo/(fs/2),'high'); %theta filter
Lf = zeros(size(L));
Ae = zeros(size(L));
for iC = 1:Nc
    Lf(:,iC) = filtfilt(Blb, Blc, L(:,iC));  %lowpass
    Lf(:,iC) = filtfilt(Bhb, Bhc, Lf(:,iC)); %then highpass
    Ae(:,iC) = abs(hilbert(Lf(:,iC)));
end

% Threshold summed amplitude envelopes
inds = max(1, round(Ns/2-60*fs*20)):min(Ns, round(Ns/2+60*fs*20)); %use middle 40min
sAe = sum(Ae, 2);
thresh = ThetaThStd*median(sAe(inds));
tInds = sAe>thresh; %inds where theta is strong

% Display theta power
fprintf('TT  \tSwr Pow\tTheta Pow\n')
for iC = 1:Nc
    cpow = mean(Ae(tInds,iC)); %mean theta power for this channel
    fprintf('TT%0.2d\t%0.2f\t%0.2f\n', iC, swrPower(iC), cpow)
end
disp('')

% Plot
if PlotTheta
    figure()
    inds = max(1, round(Ns/2-60*fs*5)):min(Ns, round(Ns/2+60*fs*5)); %plot middle 10min
    axs = nan(1, Nc);
    for iC = 1:Nc
        axs(iC) = subplot(pRow,pCol,iC);
        plot(T(inds), L(inds,iC), 'b')
        hold on
        plot(T(inds), Lf(inds,iC), 'r')
        cpow = mean(Ae(tInds,iC)); %mean theta power for this channel
        title({sprintf('TT%0.2d', iC), ...
            sprintf('ThetaPow: %0.1f', cpow)})
    end
end
linkaxes(axs, 'xy')

disp('Done.')


end