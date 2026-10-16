function [z,px,py,sk] = Skeletalize(sd, transitions, options)

% [z,px,py,sk] = Skeletalize(sd, transitions, options)
%
% 2D positions (sd.x, sd.y) --> 1 D data (z)
%
% INPUTS
%    sd = session data
%    transistions = cell array of zone-pairs or zones to link (order matters)
%    also requires ZoneIn, ZoneEntry, and ZoneExit to be passed in by options
%
% OUTPUTS
%    z = 1D projection (tsd)
%
% OPTIONS
%    display = true (show figures as constructing alignment)
%    points_per_transition = 50
%    trim_percent (for trimmed mean)
%    movmean_k (for smoothing) [use 0 for no smoothing]
%
% ALGORITHM
%     (1) finds tx,ty for each transition
%         for 2pt elements, tx,ty = xy at zoneExit of t1->t2
%         for 1pt elements, tx,ty = nanmean of all sd.x, sd.y pts in zone
%     (2) creates px,py lines from tx,ty sequence
%     (3) projects sd.x,sd.y onto those px,py lines
%     (4) resets px,py to trimmed mean of points that project to each px,py
%     (5) smooths px,py
%     (6) projects sd.x,sd.y onto those px,py lines (trimmean)
%     (7) resets nans so z contains same nans as sd.x,sd.y
%
% ADR 2024-12
%
% ADR 2025-11-08 . made transition points draggable (requires display=true).
% uses draggable.m from FileExchange.
% ADR 2025-11-08 . added draw_bounding_box flag (defaults false).  If true,
% then adds option to draw bounding box and only use points in that box for
% initial calculation.  All points eventually get assigned to a z.

arguments
    sd {struct}
    transitions {cell}

    options.ZoneIn = [];
    options.ZoneEntry = [];
    options.ZoneExit = [];

    options.x_func = @(sd)sd.x;
    options.y_func = @(sd)sd.y;

    options.display = false;
    options.points_per_transition = 50;
    options.trim_percent = 1;
    options.movmean_k = 5;

    options.draw_bounding_box = false;
end

assert(~isempty(options.ZoneIn), 'Must pass in ZoneIn list.');
assert(~isempty(options.ZoneEntry), 'Must pass in ZoneEntry times.');
assert(~isempty(options.ZoneExit), 'Must pass in ZoneExit times.');
assert(length(options.ZoneIn) == length(options.ZoneEntry), 'ZoneIn, ZoneEntry, and ZoneExit must match.');
assert(length(options.ZoneIn) == length(options.ZoneExit), 'ZoneIn, ZoneEntry, and ZoneExit must match.');
ZoneIn = options.ZoneIn;
ZoneEntry = options.ZoneEntry;
ZoneExit = options.ZoneExit;

x = options.x_func(sd);
y = options.y_func(sd);

%% find x,y coords of transition sequence
nTransitions = length(transitions);

zone_leave = ZoneIn(1:(end-1));
zone_enter = ZoneIn(2:end);

tx = nan(nTransitions,1);
ty = nan(nTransitions,1);
for iT = 1:nTransitions
    if length(transitions{iT}) == 2
        these_transitions = (zone_leave == transitions{iT}(1) & zone_enter == transitions{iT}(2));
        T = ZoneExit(these_transitions);
        tx(iT) = nanmean(x.data(T));
        ty(iT) = nanmean(y.data(T));
    elseif isscalar(transitions{iT})
        these_transitions = (ZoneIn == transitions{iT});
        x0 = x.restrict(ZoneEntry(these_transitions), ZoneExit(these_transitions));
        y0 = y.restrict(ZoneEntry(these_transitions), ZoneExit(these_transitions));
        tx(iT) = nanmean(x0.data);
        ty(iT) = nanmean(y0.data);
    end
end

if options.display
    clf
    plot(x.data, y.data, 'color', [0.5 0.5 0.5 0.5], 'markersize', 1);
    hold on
    h = gscatter(tx, ty, 1:nTransitions);
    set(h, 'MarkerSize', 50);
    legend(h, cellfun(@num2str, transitions, 'UniformOutput', false));
    draggable(h);
    title('Transition markers (draggable');
    pause;
    tx = arrayfun(@(h)h.XData, h);
    ty = arrayfun(@(h)h.YData, h);
    draggable(h, 'off');
end

%% create line between them
px = nan(options.points_per_transition, nTransitions-1);
py = nan(options.points_per_transition, nTransitions-1);
for iT = 2:nTransitions
    px(:,iT-1) = linspace(tx(iT-1), tx(iT), options.points_per_transition);
    py(:,iT-1) = linspace(ty(iT-1), ty(iT), options.points_per_transition);
end

px = px(:); py = py(:);
z0 = 1:length(px);

if options.display
    scatter(px,py,10,z0, 'filled');
    title('initial lines');
    pause;
end

%% draw bounding box
if options.draw_bounding_box
    done = false;
    while ~done
        title('Draw bounding box. click and hit enter when done.');
        [xbb,ybb] = ginput();
        xbb = xbb([1:end,1]); ybb = ybb([1:end,1]);
        hbb = plot(xbb,ybb,'k-');
        keep = inpolygon(x.data,y.data,xbb,ybb);
        xD = x.D(keep); yD = y.D(keep);
        answer = questdlg('BoundingBox OK?', 'Check', 'Yes','No', 'Yes');
        switch answer
            case 'Yes'
                done = true;
            case 'No'
                delete(hbb);
        end
    end
else
    xD = x.D;
    yD = y.D;
end

%% align points

index_z = dsearchn([px py], [xD yD]);

% clean up px py
for iZ = 1:length(px)
    px(iZ) = trimmean(xD(index_z==iZ), options.trim_percent);
    py(iZ) = trimmean(yD(index_z==iZ), options.trim_percent);
end

%% fill
index_z = dsearchn([px py], [x.data, y.data]);

ix = 1:length(px);
nan_x = isnan(px);
px(nan_x) = interp1(ix(~nan_x), px(~nan_x), ix(nan_x));
nan_y = isnan(py);
py(nan_y) = interp1(ix(~nan_y), py(~nan_y), ix(nan_y));

if options.movmean_k > 0
    px = movmean(px, options.movmean_k);
    py = movmean(py, options.movmean_k);
end

z = Apply_Skeletalization(sd, px, py, display = options.display);
sk = @(sd)Apply_Skeletalization(sd, px, py);