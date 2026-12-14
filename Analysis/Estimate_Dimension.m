function [D, D_boot] = Estimate_Dimension(Q, options)

% D = Estimate_Dimension(Q, options)
%
% INPUTS
%   Q = tsd (generally a Q matrix, but works with any nD tsd
%   Q input can also be a cell array of tsds (such as {sd.x, sd.y} or a Map_2D_to_1D object
%
% OPTIONS
%    display = true;
%
% OUTPUTS
%    estimate of dimension based on
%       Grassberger, P., & Procaccia, I. (1983).
%       Measuring the strangeness of strange attractors.
%       Physica D: nonlinear phenomena, 9(1-2), 189-208.
%
% ADR 2026 12 11

arguments
    Q = []; % tsd of dimensions to estimate (works with any tsd)

    options.k_proportion = 0.33;
    options.subsample = 1000;
    options.nBoot = 10;
    options.display = true;
end
data_as_distances = false;

% --- call with empty Q to show test cases
if isempty(Q) 
    nD = 5; 
    [xD, yB] = ndgrid(1:nD, 1:options.nBoot);
    D_boot = nan(nD, options.nBoot);    
    for iD = 1:nD
        for iBoot = 1:options.nBoot
            D_boot(iD,iBoot) = ED_internal(rand(options.subsample,iD));
        end
    end

    plot(xD(:), D_boot(:),'o');
    lsline
    line([0 nD+1], [0 nD+1], 'color', 'k');
    D = mean(D_boot);
    xlabel('Dimensionality of input'); ylabel('Estimated dimension'); title('Uniform random sample')
    return
end


% ---  GATHER DATA
if iscell(Q)
    % check if input is {tsd(T,a),tsd(T,b),tsd(T,c)} rather than tsd(T,[a b c])
    % make sure all elements are the same size
    for iQ = 2:length(Q)
        assert(length(Q{iQ})==length(Q{1}), "cell array element sized don't match (at cell entry %d).", iQ);
        assert(all(Q{iQ}.time==Q{1}.time), "cell array element times don't match (at cell entry %d).", iQ);
    end
    dataQ = Q{1}.data;
    for iQ = 2:length(Q)
        dataQ = cat(2, dataQ, Q{iQ}.data);
    end
    [nT, nD] = size(dataQ);
elseif isa(Q, "tsd")
    % Q is a single tsd
    dataQ = full(Q.data);
    [nT, nD] = size(dataQ);
elseif isa(Q, "Map_2D_to_1D")
    dataQ = Q.D(:);
    nT = numel(dataQ);
    data_as_distances = true;
else
    error("Unknown call.")
end

if options.display
    cla; hold on;
end

if nT <= options.subsample
    D = ED_internal(dataQ);
    D_boot = D;
else
    D_boot = nan(options.nBoot,1);
    for iBoot = 1:options.nBoot
        D_boot(iBoot) = ED_internal(dataQ(randi(nT, [options.subsample 1]),:));
    end
    D = mean(D_boot, "omitnan");
end

    function D = ED_internal(dataQ0)
        nT_subsample = size(dataQ0,1);

        % --- DISTANCES
        if data_as_distances
            distances = dataQ0(:);
        else
            distances = pdist(dataQ0)';
        end
        distances(distances==0) = nan;

        % --- calculate k
        min_dist = min(distances(:), [], "omitnan");
        max_dist = max(distances(:), [], "omitnan");
        k = linspace(min_dist, min_dist + (max_dist - min_dist) * options.k_proportion, max(10, floor(sqrt(nT_subsample))));

        counts = sum(distances < k, "omitnan") / (nT_subsample.^2);

        % dimension estimate
        keep = ~isnan(counts) & counts > 0;
        [a,b] = polyfit(log(k(keep)),log(counts(keep)),1);
        D = a(1);

        % --- display
        if options.display
            plot(k, counts,'-o');
        end

    end
end