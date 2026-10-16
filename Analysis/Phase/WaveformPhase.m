function [waveformphase, asymmetryindex, asc_dur, desc_dur, ascending_start, descending_start] = WaveformPhase(csc,fmin,fmax,varargin)

% Estimates phase using the waveform-based method described in Belluscio
% et al (2012; doi: 10.1523/?JNEUROSCI.4122-11.2012) for oscillations in the
% bandwidth defined by fmin and fmax. Asymmetry index is computed
% following the description in the same paper. Code sourced from Robert
% Schmidt, adapted to adrlab conventions by amw.
%
% Phase ranges from -pi:pi (conversion to degrees is an option). Following
% the convention of the paper, trough of theta is assigned -pi, while the
% subsequent theta peak is assigned 0.
%
% INPUTS
% csc - unfiltered tsd of an LFP recording
% fmin - low frequency cutoff
% fmax - high frequency cutoff
%
% OUTPUTS
% waveformPhase - tsd of phase of theta oscillation, estimated using the waveform-based method
% asymmetryIndex - tsd cycle by cycle measure of ascending/descending
% asymmetry. Range is each cycle's start point (ie. the trough)
%
%
%original notes (from RS):
% returns phase [DEG] that accounts for the waveform of the LFP oscillation
% implementation  for LFP theta-oscillations
% inputs:
% signal - raw voltage trace or lfp
% fs - sampling frequency
% fmin, fmax - frequency range of interest (eg for theta we used fmin=6.5,
% fmax = 11)
% written by RS 2012
%
% amw 21Nov2012

degrees = false; %defaults to phase in radians

process_varargin(varargin);

fs = 1/csc.dt;
R = csc.range;

maxper = ceil(fs / fmin);
minper = floor(fs / fmax);

%feeg = mybandpassfilter(csc.data,1,80,fs,2); % apply broad bandpass filter to preserve waveform
eeg = FiltSig(csc,1,80,128);
feeg = eeg.data;
% feeg = csc.data;

minima_feeg = LocalMinima(feeg,minper); % local minima of the filtered signal

asymmetry = NaN(length(minima_feeg),1);
waveformphase = NaN(length(csc.data),1);
asc_dur = NaN(length(minima_feeg),1);
desc_dur = NaN(length(minima_feeg),1);
ascending_start = NaN(length(minima_feeg),1);
descending_start = NaN(length(minima_feeg),1);
for i = 3:(length(minima_feeg)-2) % loop through all potential theta cycles (ignore border cycles)
    periodlength = minima_feeg(i+1) - minima_feeg(i); % determine length of current cycle
    if (periodlength < (maxper)) && (periodlength > minper) % check if cycle length is in theta range
        theta_times = minima_feeg(i):minima_feeg(i+1);
        [~, tmp] = max(feeg(theta_times)); % determine local peak of that cycle
        ind_local_max = tmp + minima_feeg(i); % index of the peak
        ascending_times = minima_feeg(i):ind_local_max; % ascending part of the cycle
        descending_times = ind_local_max:minima_feeg(i + 1); % descending part of the cycle
        asc_dur(i) = ind_local_max - minima_feeg(i); % duration of the ascending part
        desc_dur(i) = minima_feeg(i + 1) - ind_local_max; % duration of the descending part
        waveformphase(ascending_times)=((ascending_times - minima_feeg(i)) ./ asc_dur(i)) .* 180; % assign phase through linear interpolation
        waveformphase(descending_times)=((descending_times - ind_local_max) ./ desc_dur(i)) .* 180 + 180;
        asymmetry(i) = asc_dur(i) ./ desc_dur(i); % ratio
        ascending_start(i) = csc.T(ascending_times(1));
        descending_start(i) = csc.T(descending_times(1));
    end
end

if degrees;
    waveformphase = tsd(csc.range,(waveformphase));
else
    waveformphase = tsd(csc.range,deg2rad(waveformphase));
end
tVec = R(minima_feeg);
asymmetryindex = tsd(tVec,(asymmetry));


% mins = LocalMinima(x, NotCloserThan, LessThan)
%
% finds positions of all local minima in input array
% in the case that it goes down, stays level, then goes up,
% the function finds the earliest point of equality
%
% second optional argument gives minimum distance between
% two minima - if 2 are closer than this, it choses the lower between them.
%
% 3rd optional argument lets you only have minima less than a certain number
% use this option if you are computing minima of a long array - it'll take way
% less time and memory.
%
% endpoints will not be counted as minima.
%
% This program is the curse of my life.  Why can't things be simple?

function Mins = LocalMinima(x, NotCloserThan, LessThan)

if min(size(x))>1
    error('x should be a vector');
end
x = x(:);
nPoints = length(x);


% only look at those below LessThan
if nargin<3
    BelowThresh = (1:nPoints)';
else
    BelowThresh = find(x<LessThan);
end
xBelow = x(BelowThresh);
%indBelow = find(BelowThresh);
GapToLeft = find(diff([0; BelowThresh])>1);
GapToRight = find(diff([BelowThresh; nPoints+1])>1);

% compute left and right signs, bearing in mind that some points are missing
sDiff = sign(diff(xBelow));
LeftSign = [1; sDiff];
LeftSign(GapToLeft) = -1;
RightSign = [sDiff; -1];
RightSign(GapToRight) = 1;

% OK, now any zero right signs need to be replaced with next non-zero ...
Zeros = find(RightSign==0);
for i=fliplr(Zeros(:)')
    RightSign(i) = RightSign(i+1);
end

% now we can find local minima
Mins = BelowThresh(find(LeftSign<0 & RightSign>0));

% now remove any that are too close

if nargin>=2
    while 1
        TooClose = find(diff(Mins)<NotCloserThan);
        if isempty(TooClose)
            break;
        end
        %        Vals = x(Mins(TooClose:TooClose+1));
        Vals = [x(Mins(TooClose)) , x(Mins(TooClose+1))];
        [~, Offset] = max(Vals,[],2);
        Delete = TooClose + Offset -1;
        Mins(unique(Delete)) = [];
    end
end

return

if nargin<3
    LessThan = inf;
end



nPoints = length(x);
nMins = 0;
ArraySize = floor(nPoints/10);
Mins = zeros(ArraySize,1);
PrevSign = 1;
for i=1:length(x)-1
    NextSign = sign(x(i+1)-x(i));
    
    % do we have a minimum?
    if (PrevSign<0 & NextSign>0 & x(i)<LessThan)
        nMins = nMins+1;
        Mins(nMins) = i;
    end
    
    % reset PrevSign, if we are not in equality situation
    if NextSign
        PrevSign=NextSign;
    end
end

% use only those we have
if nMins<ArraySize
    Mins(nMins+1:ArraySize) = [];
end

% look for duplicates

if nargin>=2
    while 1
        TooClose = find(diff(Mins)<NotCloserThan);
        if isempty(TooClose)
            break;
        end
        Vals = x(Mins(TooClose:TooClose+1));
        [~, Offset] = max(Vals,[],2);
        Delete = TooClose + Offset -1;
        Mins(unique(Delete)) = [];
    end
end

return


nPoints = length(x);

% use a trick to save memory - with findstr
s = int8([1 sign(diff(x))]);


Zeros = find(s==0);
NonZeros = uint32(find(s~=0));

% wipe zeros ...
s(Zeros) = [];

%mins = find(s(1:nPoints-1)==-1 & s(2:end)==1);
mins = double(NonZeros(findstr(s, [-1 1])));

if nargin>=3
    mins = mins(find(x(mins)<LessThan));
end

if nargin>=2
    while 1
        TooClose = find(diff(mins)<NotCloserThan);
        if isempty(TooClose)
            break;
        end
        Vals = x(mins(TooClose:TooClose+1));
        [~, Offset] = max(Vals,[],2);
        Delete = TooClose + Offset -1;
        mins(unique(Delete)) = [];
    end
end
