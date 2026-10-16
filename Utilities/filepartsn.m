function varargout = filepartsn(fd, options)

% [a, b ... n] = filepartsn(fd)
%
% acts like fileparts but allows you to pull multiple tails off at once
% puts all the "rest" in the first argument.
%
% options: xt : if true, then last element pulls extension like fileparts
%               if false, then last element is the filename including extension
%               default is false
%
% Thus 
%  [a,b,c,d] = filepartsn('e:\d1\d2\d3\fn.xt');
%  d = 'fn.xt'; c = 'd3', b = 'd2', a = 'e:\d1'
%
%  [a,b] = filepartsn(fd) always acts like fileparts
%  [a,b,c] = filepartsn(fd, xt=true) always acts like fileparts
%
% ADR 2025-07-14

arguments
    fd (1,:) char;
    options.xt = false;
end

iOut = nargout;

if options.xt
    [a,b,c] = fileparts(fd);
    fd = fullfile(a,b);
    varargout{iOut} = c;
    iOut = iOut-1;
else
    [fd,b,c] = fileparts(fd);
    varargout{iOut} = [b c];
    iOut = iOut-1;
end
    
while iOut > 1
    [fd,b] = fileparts(fd);
    varargout{iOut} = b;
    iOut = iOut-1;
end
varargout{1} = fd;
