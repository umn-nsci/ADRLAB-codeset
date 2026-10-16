function [target, ports] = GetProbeTarget(sd)

assert(isfield(sd.ExpKeys, 'SiProbe'));
target = sd.ExpKeys.SiProbe.Target;
ports = sd.ExpKeys.SiProbe.IntanPort;