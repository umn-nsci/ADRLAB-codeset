function [C,dx,dy,ddx,ddy] = Curvature(x,y)

% function [C,dx,dy,ddx,ddy] = Curvature(x,y)
% calculates the following parameters 
% (removes nans first, otherwise nans propogate with differentiation
% operations)
%
% dx, dy: velocity
% ddx, ddy: acceleration
% C: curvature, as defined by Hart 1999 (Int J Med Informatics) 
% C(t) = (dx(t) * ddy(t) + dy(t) * ddx(t))*(dx(t)^2+dy(t)^2)^-3/2
%
% ADR 2012 Nov
% updated 2015 Jan
% updated 2020 Aug to use dxdt0 rather than dxdt

assert(isa(x,'tsd') || isa(x,'ctsd'));
assert(isa(y,'tsd') || isa(y, 'ctsd'));
assert(all(x.range==y.range));

%---

T = x.range;

dx = dxdt0(x); dx = tsd(T, dx.data(T, 'extrapolate', nan));
dy = dxdt0(y); dy = tsd(T, dy.data(T, 'extrapolate', nan));
ddx = dxdt0(dx); ddx = tsd(T, ddx.data(T, 'extrapolate', nan));
ddy = dxdt0(dy); ddy = tsd(T, ddy.data(T, 'extrapolate', nan));

N = (dx.data .* ddy.data + dy.data .* ddx.data);
D = (dx.data.^2 + dy.data.^2).^(1.5);

C = tsd(T, N./D);