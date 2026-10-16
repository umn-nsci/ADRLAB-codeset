function [z, ppc, shuff] = z_Normalized_PPC(phase_tsd, S, options)

%  z = z_Normalized_PPC(phase_tsd, S, options)
%
% Gets mean pairwise phase consistency (PPC) for each cell using Equations 14 &
% 15 from Vinck et al., (2010). Shuffle control gets mean PPC at randomly
% selected times for each cell
%
% INPUT
%   phase_tsd = tsd of phase (from InstSig)
%   S = cell array of ts spikes (typically sd.S)
%
% OUTPUT
%   z = vector (1 X nCells) containing zscored PPC for each cell
%
% OPTIONS
%   nShuffles (double) = number of shufles per cell (default = 50)
%   limit_spikes = only uses spikes occuring between limit(:,1) and limit(:,2)
%           note if limit is empty, uses all spikes
%   subsample_limit = if nSpikes > subsample_limit, subsample to subsample_limit
%   t0,t1 - for shuffling ISIs (uses min/max S, phase_tsd), but could pass in TimeOnTrack/TimeOffTrack
%
% PJC original 2022/2023
% ADR modified 2025

arguments
    phase_tsd (1,1) tsd;
    S (1,:) cell;
    
    options.nShuffles = 50;
    options.subsample_limit = 1000;
    
    options.limit_spikes = [];
    
    options.t0 = min([cellfun(@starttime, S), phase_tsd.starttime]);
    options.t1 = max([cellfun(@endtime, S), phase_tsd.endtime]);
    
    options.waitbar_title = 'PPC';
end

assert(isempty(options.limit_spikes) || all(options.limit_spikes(:,2) > options.limit_spikes(:,1)));
assert(options.t1 > options.t0);

nC = length(S);

% limit spikes
if ~isempty(options.limit_spikes)
    for iC = 1:nC
        S{iC} = S{iC}.restrict(options.limit_spikes(:,1), options.limit_spikes(:,2));
    end
end

% do ppc and shuffles for each cell
    function ppc = Calculate_one_PPC(S)
        
        function spike_phase = calculate_spike_phase(S0)
            if S0.length > options.subsample_limit
                T = randsample(S0.time, options.subsample_limit);
            else
                T = S0.time;
            end
            spike_phase = phase_tsd.data(T);
        end
        
        function pack_cos_sin(iP, spike_phase)
            nT = length(spike_phase);
            c = cos(spike_phase);
            c0(iP,1:nT,1:nT) = repmat(c, 1, nT);
            c1(iP,1:nT,1:nT) = repmat(c', nT, 1);
            s = sin(spike_phase);
            s0(iP,1:nT,1:nT) = repmat(s, 1, nT);
            s1(iP,1:nT,1:nT) = repmat(s', nT, 1);
        end
        
        % initialize
        real_spike_phase = calculate_spike_phase(S);
        maxT = length(real_spike_phase);
        c0 = gpuArray(nan(options.nShuffles+1, maxT, maxT, 'single'));
        c1 = c0; s0 = c0; s1 = s0;
        
        % real data
        pack_cos_sin(1, real_spike_phase);
        
        % shuffle ISIs
        S_shuff = ShuffleISIs(repmat({S}, options.nShuffles, 1), options.t0, options.t1);
        for iS = 1:options.nShuffles
            pack_cos_sin(iS+1, calculate_spike_phase(S_shuff{iS}));
        end
        
        % dot product
        dotproduct = c0 .* c1 + s0 .* s1;
        
        ppc = nan(options.nShuffles+1, 1);
        triu = true(maxT);
        for iP = 1:options.nShuffles+1
            ppc(iP) = mean(dotproduct(iP,triu), 'omitnan');
        end       
    end

ppc = nan(1,nC);
shuff = nan(options.nShuffles, nC);
if ~isempty(options.waitbar_title), hW = waitbar(0, options.waitbar_title); end
for iC = 1:nC
    if ~isempty(options.waitbar_title), waitbar(iC/nC, hW); end
    ppc0 = Calculate_one_PPC(S{iC});
    ppc(iC) = ppc0(1);
    shuff(:,iC) = ppc0(2:end);
end
if ~isempty(options.waitbar_title), delete(hW); end

mu = mean(shuff, 'omitnan');
sigma = std(shuff, 'omitnan');
z = (ppc - mu)./sigma;

end
