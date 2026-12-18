function [p_adj, c, p_raw] = group_bonferroni(a, b, options)

% [p_adj, c, p_raw] = group_bonferroni(a, b, options)
% 
% cuts data into means using GroupMean and then does False Discovery Rate analyses on them
% INPUTS
%  a,b - m_a x n and m_b x n data sets to be compared
% OUTPUTS
%  p_adj - FDR adjusted p values
%  c - centers of the new p values
%  p - raw p values
% OPTIONS
%  x = x values of data (assumed to be 1:n)
%  nBins = assumed to be n/5
%  comparison_function = "ranksum" or "ttest2"
%  FDR_method = "bonferroni", "benjamini-hochberg", "bh-bioinformatics", "storey-q" 
% Note, benjamini-hochberg and bh-bioinformatics should produce identical answers
% Note, bh-bioinformatics and storey-q require the bioinformatics toolbox

arguments
    a 
    b

    options.x = 1:size(a,2);
    options.nBins = size(a,2);

    options.comparison_function {mustBeMember(options.comparison_function, ["ranksum", "ttest2"])} = "ranksum";
    options.FDR_method {mustBeMember(options.FDR_method, ["bonferroni", "benjamini-hochberg", "bh-bioinformatics", "storey-q"])} = "storey-q";
end

assert(size(a,2)==size(b,2));
nA = size(a,1);
nB = size(b,1);

if options.nBins == numel(options.x)
    muA = a; cA = options.x;
    muB = b; cB = options.x;
elseif options.nBins < numel(options.x)
    for iA = 1:nA
        [muA(iA,:), cA] = GroupMean(a(iA,:), options.x, 'nBins', options.nBins);
    end
    for iB = 1:nB
        [muB(iB,:), cB] = GroupMean(b(iB,:), options.x, 'nBins', options.nBins);
    end
else
    error("nBins must be <= length(x)");
end
assert(all(cA==cB));

c = cA;
p_raw = nan(options.nBins,1);

switch options.comparison_function
    case "ranksum"
        for iX = 1:size(muA,2)
            if all(isnan(muA(:,iX)) | all(isnan(muB(:,iX))))
                p_raw(iX) = nan;
            else
                p_raw(iX) = ranksum(muA(:,iX), muB(:,iX));
            end
        end
    case "ttest2"
        [~,p_raw] = ttest2(muA, muB);
    otherwise
        error("Unknown function to use.");
end

p_adj = adjust_p_for_multiple_comparisons(p_raw, FDR_method = options.FDR_method);

% switch options.FDR_method
%     case "bonferroni"
%         p_adj = min(p_raw * sum(~isnan(p_raw(:))),1);
%     case "benjamini-hochberg"
%         p_adj = mafdr(p_raw, 'BHFDR', true);
%     case "storey-q"
%         assert(sum(~isnan(p_raw)) > 200); % this doesn't work with too few samples
%         [~,p_adj] = mafdr(p_raw);
%     otherwise
%         error("Unknown FDR method to use")
% end

end


