function [A,W] = Find_Neural_Assemblies(Q, options)

% A = Find_Neural_Assemblies(Q)
%
% uses methods from Tort et al 2013 and Oberto..Wiener 2022 to identify
% neural assemblies from a Q matrix.
%
% returns n_assemblies = n_cells
%
% ADR 2024-12
% Version 0.0

arguments
    Q {tsd};
    options.zscore_cells {logical} = false;
    options.n_iterations {isinteger} = 100;
    options.nC {isinteger} = size(Q.data,2);
end

Z = Q.data;
if options.zscore_cells
    for iC = 1:options.nC
        Z(:,iC) = zscore(Z(:,iC));
    end
end

% fast_ica does PCA then ICA
W = fast_ica(Z, options.nC, options.n_iterations);
A = tsd(Q.time, Z*W);
