function h = arrow(x, y, varargin)

% arrow(x, y, varargin)
% 
% x = [x1 x2]
% y = [y1 y2]
%
% uses quiver to draw an arrow from <x1,y1> to <x2,y2>
% passes varargin to quiver
%
% ADR 2026


assert(numel(x) ==2);
assert(numel(y) ==2);

u = x(2) - x(1);
v = y(2) - y(1);

h = quiver(x(1), y(1), u, v, 0, varargin{:});