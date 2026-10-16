function Vout = interp1nan(X,V,Xq,method,extrapval)

arguments
    X 
    V
    Xq
    method = "linear"
    extrapval = nan;
end

kq = ~isnan(Xq);
kx = ~isnan(X);

Vout = nan(size(Xq));

v0 = interp1(X(kx),V(kx),Xq(kq), method, extrapval);
Vout(kq) = v0;
end

