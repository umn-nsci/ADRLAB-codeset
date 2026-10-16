function iX = binsearch(X,t,options)

% iX = binsearch(X,t)
%   X = array
%   t = single element
%   finds first instance of t >= X_i in X through recursive binsearch
%  
% if options.extrapolate (default true), then returns X(1) if t<X and X(end) if t>X
% 

arguments
    X
    t
    options.a = 1;
    options.b = length(X);
    options.extrapolate = true;
end

if t < X(1)
    if options.extrapolate
        iX = 1;
    else
        iX = nan;
    end
    return
elseif t > X(end)
    if options.extrapolate
        iX = length(X);
    else
        iX = nan;
    end
    return
end

a = options.a;
b = options.b;

if b-a < 1000
    iX = a + find(X(a:b) < t, 1, 'last');
else
    c = floor((a+b)/2);
    if X(c) == t
        iX = c;
    elseif X(c) > t
        iX = binsearch(X,t,a=a,b=c);
    else % X(c) < t
        iX = binsearch(X,t,a=c,b=b);
    end
end
        
    