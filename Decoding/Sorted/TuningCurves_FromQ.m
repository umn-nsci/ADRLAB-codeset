function TC = TuningCurves_FromQ(Q, D, options)

% TC = TuningCurves_FromQ(Q, {D1, D2, D3, ...,} varargin)
%
% 
% INPUTS:
%      Q -- A Q matrix of binned cell spike counts. Generated with
%           MakeQFromS, MakeQFromS_NonUniformTime, etc.
%
%      Di -- a set of dimensions
%         Di can be {Xi, min, max, nbin}
%         Di can be {Xi, nbin}
%         Di can be {Xi}
%         Di can be Xi
%            where
%              min = minimum along that dimension 
%                 (defaults to minimum value on that dimension)
%              max = maximum along that dimension
%                 (defaults to maximum value on that dimension)
%              nBins = number of bins along that dimension (defaults to 64)
%              Xi is a class tsd or ctsd along which we are finding the tuning
%
%       NOTE: For occupancy calculation to work properly, limiting of data
%       in a TSD should be done using 'mask' not 'restrict' as it is
%       critical that TSs and time between them be retained.
% 
% OUTPUTS:
%    TC -- an object containing the following components
%       Hn - an n+1-dimensional matrix of AVG RATE occuring at each bin
%          first dimension indexes cells, second and further dimensions
%          index Di
%       V - matrix of Standard Deviation of firing rate across samples
%       min - minimum values along each dimension
%       max - maximum values along each dimension
%       nBin - number of bins along each dimension
% GWD 12 March 2020. Based on an adaption of TuningCurves.
% ADR Jan 4 2021: Renamed the output H field to be Hn to mirror TuningCurves
%      whereby H represents the raw counts (not computed here) and 
%      Hn represents the occupancy normalized values. 
%      Legacy applications of output TC.H will crash.
% ADR Oct 2 2026: changed to use new options format.
%      Changed to take dt as an option (so can have variable dt)
%      defaults to tsd dt of Q (scalar median)

arguments
    Q (1,1) tsd
    D cell

    options.epsilon = 1e-5;
    options.dt = Q.dt;
    options.tStart = Q.starttime;
    options.tEnd = Q.endtime;
end

% checks
assert(isscalar(options.dt) || length(options.dt)==length(Q));

%---------------------
% Q 
% Normalize Q Data based on length of the time bin. (so Q becomes FR)
%---------------------
Q.D = Q.data./options.dt;

%--------------------
% Unpack inputs
% V = cell array of tsd or ctsd of each dimension
% nV = array of bins for each dimension
%--------------------

nC = size(Q.data,2);
nD = length(D);
X = cell(1,nD);
minX = nan(1,nD);
maxX = nan(1,nD);
binX = nan(1,nD,1);

for iD = 1:nD
	V = D{iD};
	if isa(V, 'tsd') || isa(V, 'ctsd')
		X{iD} = V;
		minX(iD) = min(X{iD}.data())-options.epsilon;
		maxX(iD) = max(X{iD}.data())+options.epsilon;
		binX(iD) = binDefault;
	else
		switch length(V)
			case 1 % {Di}
				X{iD} = V{1};
				minX(iD) = min(X{iD}.data())-options.epsilon;
				maxX(iD) = max(X{iD}.data())+options.epsilon;
				binX(iD) = binDefault;
			case 2 % {Di, nB}
				X{iD} = V{1};
				minX(iD) = min(X{iD}.data())-options.epsilon;
				maxX(iD) = max(X{iD}.data())+options.epsilon;
				binX(iD) = V{2};
			case 4 % {Di, min, max, nB}
				X{iD} = V{1};
				minX(iD) = V{2};
				maxX(iD) = V{3};
				binX(iD) = V{4};
			otherwise
				error('Unknown calling structure.');
		end
	end % dimenision D
	assert(size(X{iD}.data(),2)==1, 'X(%D) multidimensional');
end


%--------------------
% RESTRICT
%--------------------
% restrict data to be in range for which we have 
% sufficient data
for iD = 1:nD
	X{iD} = X{iD}.restrict(options.tStart, options.tEnd);
    
    % Make sure no behavioral data sit equal to the last bin as this causes
    % problems with histcn
   [~, Mask] = X{iD}.restrictdata(minX(iD),maxX(iD)-options.epsilon);
   X{iD}.D(~Mask.D) = nan;
end

Q = Q.restrict(options.tStart, options.tEnd);

%--------------------
% Calculate edges
%--------------------
E = cell(nD,1);
for iD = 1:nD
	E{iD} = linspace(minX(iD), maxX(iD), binX(iD)+1);
end


%--------------------
% Calculate Occupancy
%--------------------

% For this itteration of the tuning curve function this occupancy
% is largely irrelevant as the resulting output H is the mean FR so already
% normalized by occupancy


% What are all the time stamps from all the TSDs which need to be placed
% into bins?
fullTimeStamps = cellfun(@range,X,'UniformOutput',0);
fullTimeStamps = sort(unique(cat(1,fullTimeStamps{:})));

% How much time did the animal stay in the bin represented by the
% timestamp. Take the average of the time to the next TS (forward step) and
% the previous TS (backwards step).
stepDurF = [diff(fullTimeStamps);0];
stepDurB = [0; diff(fullTimeStamps)];
stepDuration = median([stepDurF,stepDurB],2);

nSteps = length(fullTimeStamps);
M_Data = nan(nSteps,nD);
for iD = 1:nD
	M_Data(:,iD) = X{iD}.data(fullTimeStamps);
end

% Take hist counts of tracking samples in each bin, normalized by total
% time spent in each bin (stepDuration).

% ***Note that using this method error in occupancy assignment is
% directly propotional to the distance between TS. If there is a large
% step between samples , this will pull total occupacy away from the localized bin.***

% TLDR: Having big TS jumps makes you liable to missalocate occupancy.
Occ = histcn(M_Data, E{:}, 'AccumData', stepDuration, 'FUN', @nansum);

% Bins that were not visited need to have the Mean/Std set to nan manually
unvisited = Occ == 0;

%--------------------
% Calculate fields
%--------------------
Hn = nan([nC binX]);
V = nan([nC binX]);

spikeData = full(Q.data);

% foreach cell in the SpikeList
for iC = 1:nC
    
    Sd = spikeData(:,iC);
    
    if isempty(Sd) % no spikes
        H0 = squeeze(zeros([1 binX]));
        Hn(iC,:) = H0(:);
    else  % there are spikes
        M_Data = nan(length(Q), nD);
        for iD = 1:nD
            M_Data(:,iD) = X{iD}.data(Q.time);
        end
        H0 = histcn(M_Data, E{:}, 'AccumData', Sd, 'FUN', @nanmean);
        H0(unvisited) = nan;
        Hn(iC,:) = H0(:);
        
        V0 = histcn(M_Data, E{:}, 'AccumData', Sd, 'FUN', @nanstd);
        V0(unvisited) = nan;
        V(iC,:) = V0(:);
    end
end

%-----------------------
% Build output object
%-----------------------
TC.Hn = Hn;
TC.V = V;
TC.Occ = Occ;
TC.min = minX;
TC.max = maxX;
TC.nBin = binX;
TC.tStart = options.tStart;
TC.tEnd = options.tEnd;
