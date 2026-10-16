function [ accept_reject ] = AcceptRejectByKeypress( accept_key, reject_key, reject_on_invalid )
% Wait for a keypress indicating whether an item should be accepted or
% rejected. Returns true if accept key is pressed, false if the reject key
% is pressed. If reject_on_invalid 
% 
% Args
%   accept_key : ascii character code, single char, or key-code (e.g.
%       enter=13) for the key that indicates accept. Default='enter'
%   reject_key : same as accept but indicates a rejection. Default='x'
%   reject_on_invalid : if true, any non-accept key will result
%       in the return of false. Default='false'
%
% Returns
%   boolean indicating key meaning
%
% Examples:
%
% for each trial
%   accept = AcceptRejectByKeypress()
%   if accept
%     SaveData(this_trial)
%   end
% end
%
% AcceptRejectByKeypress
%   Keypress a
%   Keypress s
%   Keypress x
% 
% ans =
% 
%      0
% 
% AcceptRejectByKeypress
%   Keypress h
%   Keypress 
% 
% 
% ans =
% 
%      1
% 
% AcceptRejectByKeypress('s')
%   Keypress h
%   Keypress s
% 
% ans =
% 
%      1
% 
% AcceptRejectByKeypress('s', 'd', true)
%   Keypress g
% 
% ans =
% 
%      0
% 
% AcceptRejectByKeypress('s', 'd', true)
%   Keypress d
% 
% ans =
% 
%      0
% 
% AcceptRejectByKeypress('s', 'd', true)
%   Keypress s
% 
% ans =
% 
%      1
% 



    %% Parse inputs
    if ~exist('reject_key', 'var') || isempty(reject_key)
        reject_key = 120;   % x is the default
    end
    
    if ~exist('accept_key', 'var') || isempty(accept_key)
        accept_key = 13;    % enter is the default
    end
    
    if ~exist('reject_on_invalid', 'var') || isempty(reject_on_invalid)
         reject_on_invalid = false;
    end
    
    %% Convert chars to ASCII key-codes
    if ischar(accept_key)
        accept_key = double(accept_key);
    end
    
    if ischar(reject_key)
        reject_key = double(reject_key);
    end
    
    %% Loop and wait for commands
    while true
        w = waitforbuttonpress; 
        if w == 1 % (keyboard press) 
            key = get(gcf,'currentcharacter'); 
            % disp(['Keypress ' num2str(key)])
            switch key
                case reject_key
                    accept_reject = 0;
                    return;
                case accept_key
                    accept_reject = 1;
                    return;
                otherwise 
                    if reject_on_invalid
                        accept_reject = 0;
                        return;
                    end
                    % Invalid, wait for a different command. 
             end
        end
    end

end

