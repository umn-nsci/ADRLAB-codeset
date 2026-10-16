function [z,w] = apply_skeletalization(sd, px, py, options)

% [z,w] = apply_skeletalization(sd, px, py)
% 
% 2D positions (sd.x, sd.y) --> 1 D data (z)
%
% INPUTS
%    sd = session data
%
% OUTPUTS
%    z = 1D projection (tsd)
%    w = distance to nearest point on projection (tsd)
%
% OPTIONS
%    display = true (show figures as constructing alignment)
%
% ALGORITHM: projects sd.x,sd.y onto those px,py lines
%   resets nans so z contains same nans as sd.x,sd.y
% 
% ADR 2024-12

arguments
   sd {struct}
   px
   py
   
   options.display = false;
end

assert(all(size(px)==size(py)));

[z,w] = dsearchn([px py], [sd.x.data, sd.y.data]);
z(isnan(sd.x.data) | isnan(sd.y.data)) = nan;

if options.display
    clf;
    scatter(sd.x.data, sd.y.data, 5, z, 'filled');
    hold on
    plot(px, py, 'k-', 'LineWidth', 2);
    pause;
end

%% output
z = tsd(sd.x.time, z);
w = tsd(sd.x.time, w);