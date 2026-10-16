function [S,F,C,P] = MakeSpectrogram(csc, varargin)

% [S,F,C] = MakeSpectrogram(csc, varargin)
%
% INPUT 
% csc - tsd of csc data 
%
% OUTPUT 
% S = spectrogram TSD
% F = frequencies
%
% VARARGIN
%
% WARNING assumes csc.data is continuous between start and end
%
% ADR 2015-08-25 from AMW previous code

process_varargin(varargin);

assert(isa(csc, 'tsd') || isa(csc,'ctsd'), 'CSC must be a [c]tsd.');

[S,F,T] = spectrogram(csc.data,hamming(1024),[],[1:300],1./csc.dt);

C = corrcoef(abs(S'));
P = mean(abs(S'));
S = tsd(T+csc.starttime,S');
