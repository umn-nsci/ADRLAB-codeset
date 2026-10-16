function bool = evalKeys_isFunction(kfn)

try
    maxInputs = nargin(kfn);
catch exception
    if strcmp(exception.identifier, 'MATLAB:nargin:isScript')
        bool = false; return
    else
        disp(exception.message)
    end
end
bool=true; return
end