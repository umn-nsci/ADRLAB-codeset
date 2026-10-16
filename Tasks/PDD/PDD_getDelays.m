function [Delays,Dadj] = PDD_getDelays(sd, varargin)
% 2018-02-06 ADR
% modified from AEP
%  [Delays,Dadj] = DD_getDelays(sd, varargin);
%  OUTPUTS
%  1.  Delays   nL x 1 double     the delay experienced by the rat on each lap (larger-later OR smaller-sooner)
%  2.  Dadj     nL x 1 double     the adjusting delay on each lap (always larger-later)

maxLaps = 101;
process_varargin(varargin);

nL = length(sd.PDD.ZoneIn);


%------------------
switch sd.PDD.World.policy
    case 'DD'
        Delays(1:nL,1)=sd.PDD.ZoneDelay;
        zoneLL = 4; zoneSS = 3;
        switch sd.PDD.World.side
            case 'left'
                delayDnStep = sd.PDD.World.incr4go4;                
            case 'right'
                delayDnStep = sd.PDD.World.incr4go3;
        end
        firstDelayed = find(sd.PDD.ZoneIn==zoneLL, 1, 'first'); %find first delayed lap
        if isempty(firstDelayed); ExcludeSessionFlag=1; [~,SSN,~]=fileparts(pwd); fprintf('%s delay side not sampled \n',SSN); else ExcludeSessionFlag=0; end
        %------------------
        if ExcludeSessionFlag ==0;
            Dadj(1:firstDelayed) = sd.PDD.ZoneDelay(firstDelayed); %set delay = starting delay until the delayed side is sampled
            for iD = (firstDelayed+1):nL
                if sd.PDD.ZoneIn(iD)==zoneLL; %delayed side sampled
                    Dadj(iD) = sd.PDD.ZoneDelay(iD);
                    %if sd.ZoneDelay(iD) ~=Dadj(iD-1)+DelayUpStep && Dadj(iD-1)~=1; error('wrong delay calculated.'); end %check
                    % removed check ADR - doesn't handle skips correctly 2016-07-01
                elseif Dadj(iD-1)~=1; %downward titration (DelayDnStep is negative)
                    Dadj(iD) = Dadj(iD-1)+delayDnStep;
                else %the delay is floored and is not changing
                    Dadj(iD)=1;
                end
            end
        end
    case 'patch'      
        Delays = sd.PDD.ZoneDelay(2:2:end);
        Dadj = sd.PDD.ZoneDelay(2:2:end);
end
end

