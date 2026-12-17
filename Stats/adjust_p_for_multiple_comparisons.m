function p_adj = adjust_p_for_multiple_comparisons(p_raw, options)

arguments
    p_raw (:,1) double;

    options.FDR_method {mustBeMember(options.FDR_method, ["bonferroni", "benjamini-hochberg", "bh-bioinformatics", "storey-q"])} = "benjamini-hochberg";
end

switch options.FDR_method
    case "bonferroni"
        p_adj = min(p_raw * sum(~isnan(p_raw(:))),1);
    case "benjamini-hochberg"
        p_adj = benjamini_hochberg(p_raw);
    case "bh-bioinformatics"
        p_adj = mafdr(p_raw, 'BHFDR', true);
    case "storey-q"
        assert(sum(~isnan(p_raw)) > 200); % this doesn't work with too few samples
        [~,p_adj] = mafdr(p_raw);
    otherwise
        error("Unknown FDR method to use")
end

end

function p_adj = benjamini_hochberg(p_raw)
p_adj = nan(size(p_raw));
valid = ~isnan(p_raw);
p_valid = p_raw(valid);
m = numel(p_valid);
[p_sorted, order] = sort(p_valid);
fdr = min(cummin(p_sorted .* (m ./ (1:m)'), 'reverse'), 1);
fdr(order) = fdr;
p_adj(valid) = fdr;
end
