function ok = OK_to_continue(varargin)

% generates two random characters and demands one type them in
% returns T/F whether you typed them in.
%
% parms: okchars

rng('shuffle');
chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';  okchars = randi(26,[2,1]);  okchars = chars(okchars);
process_varargin(varargin);

returned_chars = input([okchars, ' to continue...'], 's');
ok = strcmp(returned_chars, okchars);
