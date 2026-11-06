function [sk, px, py] = Multi_Skeletalization(fc, transitions, options)

% [sk,px,py] = multi_skeletalization(fc)
% returns a skeletalization function sk (which uses px,py) 
% which can be applied to a session to skeletalize it
%
% INPUTS
%    fc = cell array of session directories
%
%    must also pass functions to calculate zone_in, zone_entry, and
%    zone_exit from sd such as 
%       ZoneIn_func = @(sd)sd.TD.Zone_in, 
%       ZoneEntry_func = @(sd)sd.TD.Zone_Entry, 
%       ZoneExit_func = @(sd)sd.TD.Zone_Exit
%
% OUTPUTS
%    sk = function of the form    z = sk(sd);
%    px,py which can be used with apply_skeletalization
%
% OPTIONS
%    
% ALGORITHM: runs skeletalize on each directory to get px,py
%    averages px,py to get function
% 
% ADR 2024-12

arguments
    fc {cell}
    transitions
    
    options.ZoneIn_func = [];
    options.ZoneEntry_func = [];
    options.ZoneExit_func = [];
        
    options.TaskInit_func = @TaskInit;
    
    options.x_func = @(sd)sd.x;
    options.y_func = @(sd)sd.y;
    
    % skeletalize options
    options.display = false;
    options.points_per_transition = 50;
    options.trim_percent = 1;
    options.movmean_k = 5;
    options.draw_bounding_box = false;
    
end

assert(~isempty(options.ZoneIn_func), 'Must pass in ZoneIn function.');
assert(~isempty(options.ZoneEntry_func), 'Must pass in ZoneEntry function.');
assert(~isempty(options.ZoneExit_func), 'Must pass in ZoneExit function.');

nFD = length(fc);
nP = (length(transitions)-1) * options.points_per_transition;
px = nan(nFD, nP);
py = nan(nFD, nP);
hW = waitbar(0);
for iFD = 1:nFD
    sd = options.TaskInit_func(fc{iFD});
    waitbar(iFD/nFD, hW, sd.ExpKeys.SSN);
    [~, px(iFD,:), py(iFD,:)] = ...
        Skeletalize(sd, transitions, ...
           ZoneEntry = options.ZoneEntry_func(sd), ...
           ZoneExit = options.ZoneExit_func(sd), ...
           ZoneIn = options.ZoneIn_func(sd), ...
           display = options.display, ...
           points_per_transition = options.points_per_transition, ...
           trim_percent = options.trim_percent, ...
           x_func = options.x_func, ...
           y_func = options.y_func, ...
           movmean_k = options.movmean_k, ...
           draw_bounding_box=options.draw_bounding_box);
end
delete(hW);

% average px,py
px = nanmean(px)';
py = nanmean(py)';

sk = @(sd)Apply_Skeletalization(sd, px, py);

end