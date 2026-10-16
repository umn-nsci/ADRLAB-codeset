function [z] = midPoints(x)
% z = midPoints(x)
%  z(1) = (x(1)+x(2))/2; z(2) = (x(2)+x(3))/2; etc

z = arrayfun(@(a,b) (a+b)/2, x(1:(end-1)), x(2:end));

end

