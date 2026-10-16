function se = stderr(x, varargin)

% se = stderr(x, dim)
%
% given that x is an nCol x nRow, returns an nCol x 1 matrix
% however, if x is 1 x nR, returns nR x 1 matrix
% 
% removes nans 
%
% dim can be dimension to se over or "all"
% 
% ADR

% May 2022 GWD corrected to be sum(f) not length(f) as f is a logical of
% non-nan entries

se = std(x, 1, varargin{:}) ./ sum(~isnan(x), varargin{:});
