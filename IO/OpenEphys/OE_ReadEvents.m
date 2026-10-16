function [EV_on, EV_off] = OE_ReadEvents(fd, options)

% [EV_on, EV_off] = OE_ReadEvents(fd, options)
% fd = starting directory of record node
% EV_on, EV_off are tsd's.
%
% if times_only option = true, then returns times as a raw matrix
% --- times_only is useful for reading when messages were sent, 
%     as there is no way to read the messages themselves 


arguments
    fd = pwd;
    options.event_identifier = 'acq-board.rhythm.events';

    options.times_only = false;
end

% read structure.oebin
[J, OE_fd] = OE_ReadOEbin(fd);

% which event category is our directory
n_event_types = length(J.events);
EVTs = cell(n_event_types,1);
for iEVT = 1:n_event_types
    EVTs{iEVT} = J.events{iEVT}.identifier;
end
iEVT = find(strcmp(options.event_identifier, EVTs));
assert(~isempty(iEVT));

% folder where the events are
EVfn = fullfile(OE_fd, "events", J.events{iEVT}.folder_name);

% get the events
TS = readNPY(fullfile(EVfn, "timestamps.npy"));

if options.times_only
    EV_on = TS;
else
    ST = readNPY(fullfile(EVfn, "states.npy"));
    ON = ST > 0;
    OFF = ST < 0;

    % package
    EV_on = tsd(TS(ON), ST(ON));
    EV_off = tsd(TS(OFF), ST(OFF));
end
end