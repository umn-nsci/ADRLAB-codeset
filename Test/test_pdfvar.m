function test_pdfvar
% Tests the pdfvar function
%
% Feb 2018
% Brendan Hasz
% haszx010@umn.edu

th = 0.001; %error threshold
mu_o = 21.7;
sig_o = 2.3;
var_o = sig_o*sig_o;
x = linspace(0, 40, 1000);
y = normpdf(x, mu_o, sig_o);

% Basic check
sig = pdfvar(x,y);
assert(abs(sig-var_o)<th)

% Non-normalized
sig = pdfvar(x,y*30);
assert(abs(sig-var_o)<th)

% P is matrix
sig = pdfvar(x,repmat(y', 1, 7));
assert(numel(sig)==7)
assert(all(abs(sig-var_o)<th))

% Both X and P are matrix
sig = pdfvar(repmat(x', 1, 7),repmat(y', 1, 7));
assert(numel(sig)==7)
assert(all(abs(sig-var_o)<th))

% X and P are cell arrays
sig = pdfvar({x, x, x},{y, y, y});
assert(iscell(sig))
assert(length(sig)==3)
assert(all(cellfun(@(x) abs(x-var_o)<th, sig)))

end
