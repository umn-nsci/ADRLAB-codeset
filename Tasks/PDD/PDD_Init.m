function sd = PDD_Init(fd, varargin)

if nargin > 0
    sd = TaskInit(fd);
else
    fd = pwd;
    sd = TaskInit();
end


PDDfn = fullfile(sd.ExpKeys.fd, [sd.ExpKeys.SSN '-PDD']);
sd.PDD = load(PDDfn);

%% correct for taken off in CP
if length(sd.PDD.ExitingCPTime) < length(sd.PDD.EnteringCPTime)
    sd.PDD.EnteringCPTime(end) = [];
end
    
%% correct for entering CPtime
CPx = [350 410];
nPass = length(sd.PDD.EnteringCPTime);
goodPass = false(nPass,1);
for iPass = 1:nPass
     goodPass(iPass) = ...
         sd.x.data(sd.PDD.EnteringCPTime(iPass)) > CPx(1) ...
         && sd.x.data(sd.PDD.EnteringCPTime(iPass)) < CPx(2);
end
sd.PDD.EnteringCPTime = sd.PDD.EnteringCPTime(goodPass);
sd.PDD.ExitingCPTime = sd.PDD.ExitingCPTime(goodPass);
sd.PDD.EnteringSoMTime = sd.PDD.EnteringSoMTime(goodPass);
sd.PDD.EnteringZoneTime = sd.PDD.EnteringZoneTime(goodPass);
if isfield(sd.PDD, 'EnteringZoneTime_F3')
    sd.PDD.EnteringZoneTime_F3 = sd.PDD.EnteringZoneTime_F3(goodPass);
end

end