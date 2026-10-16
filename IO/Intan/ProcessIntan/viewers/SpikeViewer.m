function SpikeViewer(varargin)
% Shows Spike peak plots from Intan data.
% 
% USAGE
%
%   SpikeViewer;
%
%   OR
%
%   SpikeViewer(InputDirectoryName);
%
%   OR
%
%   SpikeViewer(peakInds);
%
%   OR
%
%   SpikeViewer(InputDirectoryName, peakInds);
%
% INPUT (optional)
%   InputDirectoryName - directory with .spikes files (default = current dir)
%   peakInds - vector of indexes to use for getting peaks (default = 6:11)
%   lims - x and y limits for spike plots (in microvolts)
%
% OUTPUT
%   Plots spikes for each TT
%
% NOTES
%   Use peak=25:30 for 64-length windows and 12:20 for 32-len windows.
%   Also, this code is designed for tetrodes.
%
% May 2017
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities


%% Parse inputs
dirIn = pwd;
peakInds = 6:11;
sensor = 'TT';
lims = [0 500];
if length(varargin)==1 && ischar(varargin{1})
    dirIn = varargin{1};
elseif length(varargin)==1 && isvector(varargin{1})
    peakInds = varargin{1};
elseif length(varargin)==2 &&  ischar(varargin{1}) && isvector(varargin{2})
    dirIn = varargin{1};
    peakInds = varargin{2};
end


%% Get SSN, channel map, and number of sensors
SSN = SSNFromPath([dirIn filesep]);
rat = SSN(1:4);
[parentPath, ~] = fileparts(dirIn);
chanMap = fullfile(parentPath, [rat '_channel_map_' sensor '.txt']);
[~, ~, tets, ~, ~] = GetChannelMap(chanMap);
Ntets = length(tets); %number of tetrodes


%% Plot each TT's spikes
tfig = figure();
for iC = 1:Ntets
    clf;
    tFname = [dirIn filesep SSN sprintf('-TT%0.2d.spikes', tets(iC))];
    if exist(tFname, 'file')==2
        [~, WV] = LoadIntanSpikes(tFname);
        if isnan(peakInds)
            peakInds = 1:size(WV, 3);
        end
        peaks = max(WV(:,:,peakInds), [], 3);
        nP = 1;
        for iX = 1:3
            for iY = iX+1:4
                subplot(2,3,nP)
                plot(peaks(:,iX), peaks(:,iY), 'k.', 'MarkerSize', 1)
                xlabel(sprintf('Ch %d', iX))
                ylabel(sprintf('Ch %d', iY))
                nP = nP + 1;
                xlim(lims)
                ylim(lims)
            end
        end
        subplot(2,3,2)
    else
        warning(['No spikes file for ' tFname])
        subplot(1,1,1)
    end
    title(sprintf('%s-TT%0.2d', SSN, tets(iC)))
    pause;
end
close(tfig);

end