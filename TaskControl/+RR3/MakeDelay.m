function W = MakeDelay(options)

% W = MakeDelay(side, delay)
%  constructs "world" W with parameters for DelayDiscounting Task

arguments
    options.nP_large = 3;
    options.nP_small = 1;

    options.side = [];
    options.delay = [];
    options.max_delay = 30;    
end

rng('shuffle');


if isempty(options.side)
    side = categorical(randi([1,2]), [1,2], ["LEFT", "RIGHT"]); %picks the larger later side
end

if isempty(options.delay)
    W.delay = randi([1,options.max_delay]);
else
    W.delay = options.delay;
end

switch upper(side)
    case {"L", "LEFT"}
        W.delayed_side = "LEFT";
        W.d.LEFT = +1;
        W.nP.LEFT = options.nP_large;

        W.base_side = "RIGHT";
        W.d.RIGHT = -1;
        W.nP.RIGHT = options.nP_small;

    case {"R", "RIGHT"}
        W.delayed_side = "RIGHT";
        W.d.RIGHT = +1;
        W.nP.RIGHT = options.nP_large;

        W.base_side = "LEFT";
        W.d.LEFT = -1;
        W.nP.LEFT = options.nP_small;
        
end
end