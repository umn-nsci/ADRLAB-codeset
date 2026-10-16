function [thisRat, thisDate, thisSession] = ParseSSN(ssn)

[thisRat, remain] = strtok(ssn, '-');  % Rxxx-...
remain = remain(2:end); % remove the -

if length(remain)>11 % unknown format
    error('SSN %s is misconstructed', ssn);
elseif length(remain)==11 % has a session letter at the end
    thisSession = remain(end);
    remain = remain(1:(end-1));
else
    thisSession = 'a';
end

thisDate = datetime(remain, 'InputFormat', 'yyyy-MM-dd');
end