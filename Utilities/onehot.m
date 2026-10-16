function [H] = onehot(C)
% Convert categorical representation to one-hot encoding.
%
% USAGE
%   H = onehot(C)
%
% INPUT
%   C - Category for each element (a vector, or if passed a matrix,
%       will one-hot each column of C separately and concatenate the 
%       one-hotted columns horizontally)
%
% OUTPUT
%   H - one-hotted matrix of C.  Size length(C)-by-length(unique(C))
%
% Apr 2018
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

% One-hot each column separately if passed matrix
if numel(C)>length(C) %passed a matrix and not a vector!
    H = [];
    for iCol = 1:size(C,2)
        H = [H, onehot(C(:,iCol))]; %#ok<AGROW>
    end
    return;
end

U = unique(C(~isnan(C))); %unique categories in C
H = zeros(length(C), length(U)); %to store one-hot code
for iC = 1:length(U) %for each category
    inds = C==U(iC); %indexes of entries which match this category
    H(inds, iC) = 1; %set them to 1
end

end