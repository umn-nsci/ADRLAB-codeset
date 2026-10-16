function [H,Edges] = CalculateSpeedHistogram(sd, varargin)

t0 = [];
t1 = [];
Edges = [];
process_varargin(varargin);

dx = dxdt(sd.x);
dy = dxdt(sd.y);
spd = tsd(dx.time, sqrt(dx.data.^2 + dy.data.^2));

if ~isempty(t0)
    assert(all(size(t0) == size(t1)));
    spd = spd.restrict(t0,t1);
end

if isempty(Edges)
    [H,Edges] = histcounts(spd.data, 'Normalization', 'pdf');
else
    H = histcounts(spd.data, Edges, 'Normalization', 'pdf');
end
    
