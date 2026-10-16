function test_pdfmean
% Tests the pdfmean function
%
% Feb 2018
% Brendan Hasz
% haszx010@umn.edu


th = 0.001; %error threshold
mu_o = 21.7;
sig_o = 2.3;
x = linspace(0, 40, 1000);
y = normpdf(x, mu_o, sig_o);

% Basic check
mu = pdfmean(x,y);
assert(abs(mu-mu_o)<th)

% Non-normalized
mu = pdfmean(x,y*30);
assert(abs(mu-mu_o)<th)

% P is matrix
mu = pdfmean(x,repmat(y', 1, 7));
assert(numel(mu)==7)
assert(all(abs(mu-mu_o)<th))

% Both X and P are matrix
mu = pdfmean(repmat(x', 1, 7),repmat(y', 1, 7));
assert(numel(mu)==7)
assert(all(abs(mu-mu_o)<th))

% X and P are cell arrays
mu = pdfmean({x, x, x},{y, y, y});
assert(iscell(mu))
assert(length(mu)==3)
assert(all(cellfun(@(x) abs(x-mu_o)<th, mu)))

end
