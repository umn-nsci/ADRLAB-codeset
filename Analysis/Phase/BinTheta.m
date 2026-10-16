function [T] = BinTheta(CSC,p2p,varargin)
% Caller function for InstSig and ThetaCycleBins to return a data structure
% with pertinent analysis details
%
% [T] = BinTheta(CSC,varargin);
%
% INPUT
%
% CSC -  tsd input with units (A.U. by [s]) from a continuously sampled channel (CSC) 
% p2p -  string containing either 'peak' (to get theta peak times), 
%        or 'trough' (to get theta trough times)
%
% OUTPUT
%
% T   - structure with four fields: 
%       1. Trange (HF and LF filter cutoff),
%       2. FiltOrder, 
%       3. Phase (theta phase [rad]) 4
%       4. peaks or troughs: times [s] of theta peaks (if p2p=='peak') or
%               times of theta troughs (if p2p=='trough')
%
% 2012-05-16 AndyP
% 2019-01-18 BMH require p2p argument as a string

Trange=[6 10];
FiltOrder=256;
process_varargin(varargin);
%---------------------
[~, ~, IP,~]=InstSig(CSC,Trange(1),Trange(2),FiltOrder);
if strcmp(p2p, 'peak')
    T.peaks = ThetaCycleBins(IP, 'p2p', true); % find theta peak times
elseif strcmp(p2p, 'trough')
    T.troughs = ThetaCycleBins(IP, 'p2p', false); % find theta trough times
else
    error('p2p argument must be either ''peak'' or ''trough''.')
end
%---------------------
T.Trange=Trange;
T.FiltOrder=FiltOrder;
T.Phase=IP;
end

