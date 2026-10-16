function walk = MakeWalk(strategy, options)

arguments
    strategy
    options.maxLaps = 500
end

switch strategy
    case 'LT0' %dont use
        walk = ones(options.maxLaps,3);
    case 'LT_1'
        nL_per_switch = options.maxLaps;
        walk = [];
        walk0 = [ones(nL_per_switch,1), zeros(nL_per_switch,2)];
        nSets = ceil(options.maxLaps / 3 / nL_per_switch);
        for iSet = 1:nSets
            rng('shuffle')
            order = randperm(3);

            for iO = 1:3
                walk = cat(1, walk, circshift(walk0,order(iO),2));
            end
        end
        walk = walk(1:options.maxLaps,:);
    case 'LT_30'
        rng('shuffle');
        nL_per_switch = 30;
        walk = [];
        % walk20 = ones(10,3)*.20;
        walk0 = [ones(nL_per_switch,1), zeros(nL_per_switch,2)];
        nSets = ceil(options.maxLaps / 3 / nL_per_switch);
        for iSet = 1:nSets
             order = randperm(3); %this for 901/902
           % order = [1,1,1]; %this is for R890
            for iO = 1:3
                walk = cat(1, walk, circshift(walk0,order(iO),2));
                % walk = cat(1,walk,walk20);
            end
        end
        walk = walk(1:options.maxLaps,:);
        walk(walk ==0) = .2;
        walk(walk==1) = .9;
end
