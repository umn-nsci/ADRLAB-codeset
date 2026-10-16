function [ peak_times, trough_times ] = GetThetaPeakTroughTimes_FromFile( ncs_path )


[csc, nsamp, nblocks] = LoadCSC(ncs_path);

% Old signal processing seems to do poorly
% [IF_theta , IA_theta , IP_theta, CSC0_theta] = InstSig_theta(csc);
% peak_times = ThetaCycleBins(IP_theta);
% trough_times = ThetaCycleBins(IP_theta, 'p2p', false);

[waveformphase, asymmetryindex,asc_dur, desc_dur,ascending_start,descending_start] = WaveformPhase(csc,6,10);
peak_times = descending_start;
trough_times = ascending_start;
end

