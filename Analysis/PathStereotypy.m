function [stereotypy, median_path, paths, D] = PathStereotypy(coords, t0, t1, options)

% [stereotypy, median_path, paths, D] = PathStereotypy(coords, t0, t1, options)
% 
% calculates median path (through resampling) and then distance to that path
%
% INPUTS
%   coords - cell array of nD tsd's.  time gets aligned to first tsd
%   t0, t1 - times of laps (numel(t1) must = numel(t0), all t0 must < t1)
% OPTIONS
%   resample_method - time or space (space not yet implemented)
%   n_per_lap - number of samples to resample (= 1000)
% OUTPUTS
%   stereotypy - mean distance to median path
%   median path - n_per_lap x nD positions of that median path
%   paths - numel(t0) x n_per_lap x nD positions
%   D - numel(t0) x n_per_lap distances
%
% ADR 2026-12-16
% 
% some useful debug checks
%  typical call: [st,mp,p,d] = PathStereotypy({sd.x, sd.y}, t0, t1);
%  see median path: plot(sd.x.data, sd.y.data, 'c', mp(:,1), mp(:,2), 'r.')
%  see distances: scatter(reshape(p(:,:,1),[],1), reshape(p(:,:,2),[],1), 10, d(:), 'filled');
%  see each lap: for iT = 1:length(st); plot(sd.x.data, sd.y.data, 'c', mp(:,1), mp(:,2), 'r.', p(iT,:,1), p(iT,:,2), 'm.'); title(num2str(st(iT,:))); pause; end

arguments
    coords (1,:) cell;
    t0 (1,:) double;
    t1 (1,:) double;

    options.resample_method {mustBeMember(options.resample_method, ["time","space"])} = "time";
    options.n_per_lap = 1000;
end

% checks
assert(numel(t1)==numel(t0));
assert(all(t0 < t1));
assert(all(cellfun(@(c)isa(c,"tsd"), coords)));
assert(options.resample_method=="time", "resample by space not yet implemented");

T = coords{1}.time;
nD = length(coords);

% calculate paths
nL = numel(t1);
paths = nan(nL, options.n_per_lap, nD);
for iL = 1:nL
    T0 = T(T>=t0(iL) & T<=t1(iL));
    T_resampled = linspace(t0(iL), t1(iL), options.n_per_lap);

    for iD = 1:nD        
        c0 = coords{iD}.data(T0);
        k = ~isnan(c0);
        p0 = interp1(T0(k), c0(k), T_resampled, "linear");
        paths(iL, :, iD) = p0;
    end
end

% median path
median_path = median(paths,1);

% distances
D = sqrt(sum((paths - median_path).^2,3));

% stereotpy
stereotypy = mean(D,2,"omitnan");

median_path = squeeze(median_path);

end



