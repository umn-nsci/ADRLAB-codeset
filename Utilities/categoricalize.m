function x1 = categoricalize(x0)
% fixes the empty entries problem with categorize

empty_entries = cellfun(@isempty,x0);
if any(cellfun(@ischar, x0))
    x0(empty_entries) = {''}; % strings
else
    x0(empty_entries) = {nan}; % numbers
end
x1 = categorical(x0);
end