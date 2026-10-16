function sd = zIdPhi(sd, options)

% sd = zIdPhi(sd, varargin)
%
% Calculates zIdPhi
% 2012-04-16 AndyP added arbitrary (tstart, tend) times
% 2012-06-21 AndyP fixed x,y assignment error line 17
% 2012-06-21 AndyP added VT1 or VT2 option
%
% 2012-07-25 ADR tend defined as ExitingCPTime
% 2013-01-21 AndyP added checks for sorted timestamps, dxdt returns error if timestamps are out of order  
%
% 2024-06-21 ADR changed to allow "return_preference": "sd", "zIdPhi, "IdPhi"
%
% 2025-02-13 CMG added 'omitnan' to line 70 : IdPhi(iL) = sum(abs(dphi0.data()), 'omitnan');

arguments
    sd

    options.x = sd.x;
    options.y = sd.y;

    options.return_preference (1,1) string {mustBeMember(options.return_preference, ["sd", "zIdPhi", "IdPhi"])} = "sd";    

    options.dxdtWindow = 0.5;
    options.dxdtSmoothing = 0.1;

    options.use_dxdt0 (1,1) logical = false;
    options.fix_sort (1,1) logical = true;

    options.tstart (:,1) double = [];
    options.tend (:,1) double = [];
end

tstart = options.tstart;
tend = options.tend;

if isempty(tstart)
    if isfield(sd, 'EnteringCPTime') && isfield(sd, 'ExitingCPTime')
        tstart = sd.EnteringCPTime;
        tend = sd.ExitingCPTime;
    elseif isfield(sd, 'cpEnter') && isfield(sd, 'cpExit')
        tstart = sd.cpEnter;
        tend = sd.cpExit;
    else
        error('Unknown start and end for passes through choice point.');
    end
end

assert(~isempty(tstart), 'Unknown CP entry times.');
assert(~isempty(tend), 'Unknown CP exit times.');
assert(numel(tstart)==numel(tend));

if options.use_dxdt0
    dxdt2use = @dxdt0;
else
    dxdt2use = @dxdt;
end

x = options.x;
y = options.y;

if options.fix_sort
if ~issorted(x.range); time=sort(x.range); x=tsd(time,x.data); end % cheetah (ring buffer error?) causes out of order timestamps
if ~issorted(y.range); time=sort(y.range); y=tsd(time,y.data); end
end

[ dx ] = dxdt2use(x, 'window', options.dxdtWindow, 'postSmoothing', options.dxdtSmoothing);
[ dy ] = dxdt2use(y, 'window', options.dxdtWindow, 'postSmoothing', options.dxdtSmoothing);

phi = tsd(dx.range(), atan2(dy.data(), dx.data()));
uphi = tsd(phi.range(), unwrap(phi.data()));
dphi = dxdt2use(uphi, 'window', options.dxdtWindow, 'postSmoothing',options.dxdtSmoothing);

nPasses = length(tstart);
IdPhi = nan(nPasses,1);

for iL = 1:nPasses
	dphi0 = dphi.restrict(tstart(iL), tend(iL));
	IdPhi(iL) = sum(abs(dphi0.data()), 'omitnan');
end

% construct output %
switch options.return_preference
    case 'sd'
        sd.IdPhi = IdPhi;
        sd.zIdPhi = zscore(IdPhi);
    case {'z','zIdPhi','zidphi'}
        sd = zscore(IdPhi);
    case {'IdPhi','idphi'}
        sd = IdPhi;
    otherwise
        error('Unknown return_preference: %s.', return_preference);
end



