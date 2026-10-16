function titrateOffers(self, options)

arguments
    self
    options.delay_ranges = [1 5 10 20 40];
    options.min_laps = 5; % at least this many laps at for each delay range
end

if any(options.delay_ranges > self.max_delay)
    error('Titrated delay range exceeds max delay of %d\n', self.max_delay);
end

original_offers = self.offers;
new_offers = nan(size(original_offers));
nRestaurants = length(self.nP);

rng('shuffle');
totalLaps = 0;

for iDelay = 1:length(options.delay_ranges)
    this_delay = options.delay_ranges(iDelay);
    ilap = 0;
    while ilap < options.min_laps
        for iR = 1:nRestaurants
            p = randperm(this_delay);
            new_offers(totalLaps + (1:this_delay), iR) = p;
        end
        ilap = ilap + this_delay;
        totalLaps = totalLaps + this_delay;
    end

    if iDelay == length(options.delay_ranges) % fill remaining offers with final delay range
        while totalLaps < self.max_laps
            for iR = 1:nRestaurants
                p = randperm(this_delay);
                new_offers(totalLaps +(1:this_delay), iR) = p;
            end
            totalLaps = totalLaps + this_delay;
        end
    end
end

self.offers = new_offers;
