% Process Zone
% 10/22/24
% cmg

function ProcessZone(self)

self.Check_and_Step_Solar_arc();

if ~isempty(self.last_transition) 
    if toc(self.last_transition) < self.min_transition_time
        % NEW (cmg: 2025-06-11)
        self.curZone = self.pastZone;
        return;
    end
end

if self.curZone ~= self.pastZone 
    self.last_transition = tic;
end  

switch self.curZone
    case 0
        self.curZone = self.pastZone; % this will happen once.
    case {1,2,3,4} % wait zone
        if self.next_restaurant == self.curZone
            % can get food here
            
            if self.pastZone == self.curZone + 4 || self.pastZone == 0
                % animal just entered from offer zone or was already at
                % wait zone when session started

                if self.totalLaps == 0 % if animal was already at wait zone when session started
                    self.totalLaps = self.totalLaps + 1;
                end

                self.tone_timer = tic;
                self.delay2reward = self.offers(self.totalLaps, self.curZone);
                %self.tones{self.delay2reward}.play(1); %play tone immediately upon entering WZ
                self.WriteMsg(sprintf('ACCEPT: %d s to reward in WZ %d', ...
                    self.delay2reward, self.curZone));
            end
            
            if self.delay2reward < 0
                self.delay2reward = self.delay2reward;
            elseif self.delay2reward == 0 % animal waited out reward
                self.arduinoObject.FireFeeder(...
                    self.RR1_Feeder_Numbers(self.curZone), ...
                    self.nP(self.curZone));
                self.WriteMsg(sprintf('REWARD: %d pellets in WZ %d.', ...
                    self.nP(self.curZone), self.curZone));
                self.totalPellets = self.totalPellets + self.nP(self.curZone);
                self.delay2reward = -1;  % -1 means already got reward
                self.next_restaurant = mod(self.curZone,4) + 1;
            elseif toc(self.tone_timer) > 1 
                self.WriteMsg(sprintf('WAIT ZONE: %d s to reward', self.delay2reward));
                self.tone_timer = tic;
                self.tones{self.delay2reward}.play(1);
                self.delay2reward = self.delay2reward - 1;
            end
        end

    case {5,6,7,8} % offer zone

        if self.next_restaurant == self.curZone - 4 % can get food
           
             if self.pastZone == 9 || self.pastZone == 0
                % animal just entered or session started with animal in
                % offer zone
                if self.curZone == self.first_restaurant + 4
                    % if waiting for first restaurant, animal has completed
                    % a lap
                    self.totalLaps = self.totalLaps + 1;
                end
                
                self.WriteMsg(sprintf('OFFER PRESENTED: %d s at %s', ...
                    self.offers(self.totalLaps, self.curZone - 4), ...
                    self.zoneNames{self.curZone}));
                self.delay2reward = self.offers(self.totalLaps, self.curZone -4);
                self.tone_timer = tic;
                self.tones{self.delay2reward}.play(1);
           
             elseif self.pastZone == self.curZone - 4
                
                % animal has entered offer zone from wait zone = quit
                self.next_restaurant = mod(self.curZone,4) + 1;
                self.WriteMsg(sprintf('QUIT: %d s to reward', self.delay2reward));
                self.nQuits = self.nQuits + 1;
           
             end
           
            if self.delay2reward > 0 & toc(self.tone_timer) > 1 % why do i need to make sure delay to reward is not positive?
                self.tones{self.delay2reward}.play(1);
                self.tone_timer = tic;
                self.WriteMsg(sprintf('OFFER ZONE: %d s to reward', self.delay2reward));
            end
        end

    case 9 % transition zone
        if self.pastZone == self.next_restaurant + 4
            % skipped restaurant
            self.next_restaurant = mod(self.next_restaurant,4) + 1;
            self.WriteMsg(sprintf('SKIP out of %s',  self.zoneNames{self.pastZone}));
            self.nSkips = self.nSkips + 1;
        end
end

