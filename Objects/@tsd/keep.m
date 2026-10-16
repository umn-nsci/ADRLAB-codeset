function tso = keep(tsin, keep, nanflag)

% tso = keep(tsin, OK, nanflag)
% returns a new tsd with only the elements in OK
%
% if nanflag is true or nan, then not kept values are replaced with nan
% else they are removed
%
% ADR v6.0 2011/12
%
% ADR 07 Oct 2016: added nanflag

if nargin==2, nanflag = false; end

T = tsin.range();
    
if nanflag==false
    tso = tsd(T(keep), tsin.data(T(keep)));
elseif isnan(nanflag) || nanflag==true
    % select along first dimension
    shape = size(tsin.data);
    D = reshape(tsin.data, [shape(1), prod(shape(2:end))]);
    D(~keep,:) = nan;
    D = reshape(D, [size(D,1), prod(shape(2:end))]);
    tso = tsd(T, D);
else
    error('Unknown nanflag.');
end