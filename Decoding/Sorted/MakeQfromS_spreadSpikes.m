function Q = MakeQfromS_spreadSpikes(S, DT, sigma, varargin)
%
% Q = MakeQfromS_spreadSpikes(S, DT, sigma, parameters)
%
%
% INPUTS:
%    S - a cell array of ts objects
%        (as generated, for example, by LoadSpikes)
%    DT - timestep for ctsd (measured in ms)
%    sigma - width (std dev) of convolution to apply to spikes
%
% OUTPUTS:
%    Q - a ctsd in which the main structure is a |t| x nCells histogram of firing rates
%
% PARAMETERS:
%    T_start: StartTime for the Q matrix, defaults to min(StartTime(S))
%    T_end: EndTime for the Q matrix, defaults to max(EndTime(S))
%    ProgressBar (default 'text'): if 'text', prints "converting n cells: ..."
%                                  if 'graphics', shows display bar
%                                  else shows nothing

% ADR 2016
%  version L6.0
%  status: PROMOTED

% v6.0 6 Oct 2016 Modified from MakeQfromS

assert(nargin >= 3, 'Call thus: MakeQfromS(S, DT, sigma).');
assert(isa(S, 'cell'), 'Type error: S should be a cell array of ts objects.');
assert(all(cellfun('isclass', S, 'ts')), 'Type error: S should be a cell array of ts objects.');

% --------------------
% Defaults
% --------------------

tStart = min(cellfun(@starttime, S));
tEnd = max(cellfun(@endtime, S));
maxToSpread = 10000;
process_varargin(varargin);

nCells = length(S);

%---------------------
% Limit spiking to range
%--------------------
for iS = 1:nCells
    S{iS} = S{iS}.restrict(tStart, tEnd);
end

%--------------------
% Build Q Matrix
%--------------------
T = tStart:DT:(tEnd+DT); T = T';
nT = length(T);
Q = zeros(nT, nCells);

% calculate window
w0 = floor(-5*sigma/DT); 
w1 =  ceil(+5*sigma/DT);

for iC = 1:nCells
    if ~isempty(S{iC}.data)
        nSpikes = length(S{iC}.data);
        if nSpikes > maxToSpread
            timeIndx = round((S{iC}.data - tStart)/DT)+1;
            QData = sparse(timeIndx,1, 1, nT, 1);
            Q(:,iC) = full(QData)';
        else
            S0 = S{iC}.data;
             for iS = 1:nSpikes
                 S0iS = round((S0(iS)-tStart)/DT);
                 t0 = max(1, S0iS+w0);
                 t1 = min(length(T), S0iS+w1);
                 Q0 = 0.5 * erfc((S0(iS)-(T(t0:t1)-DT/2)));
                 Q1 = 0.5 * erfc((S0(iS)-(T(t0:t1)+DT/2)));
                 Q(t0:t1,iC) = Q(t0:t1,iC) + (Q1 - Q0)/sqrt(2)/sigma;
             end % for iSpikes
        end % if too many spikes to spread
    end; % if ~empty
end		% for all cells

%--------------------
% Build standard data structure
%--------------------
Q = tsd(T, Q);




