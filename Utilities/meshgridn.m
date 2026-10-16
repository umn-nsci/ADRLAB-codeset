function [C] = meshgridn(G)
% Get coordinates of points on an N-dimensional grid
%
% INPUT
%   G - cell array, each element is a vector with grid centers in that
%   dimension
%
% OUTPUT
%   C - grid center coordinates.  Npoints-by-Ndimensions
%
% Note: this does the same thing as Matlab's ndgrid function, just the
% interface makes more sense (to me...)
%
% Nov 2017
% Brendan Hasz
% haszx010@umn.edu
% David Redish Lab, University of Minnesota Twin Cities

C = [];
for iD = length(G):-1:1 %for each dimension
    oC = C;
    C = [];
    for iE = 1:length(G{iD}) %each element in that dim,
        C = [C; G{iD}(iE)*ones(max(1,size(oC,1)),1), oC]; %#ok<AGROW>
    end
end

end