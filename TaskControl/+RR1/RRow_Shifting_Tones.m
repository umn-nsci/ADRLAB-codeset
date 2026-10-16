classdef RRow_Shifting_Tones < RR1.RRow
    properties
        
        jump_prob % Probability that an offer will jump
        jump_offers  % Range of offers that may jump
        jump_val  % Value the offer will jump
        jump_max % max value the offer can jump
        jump_min % min value the offer can jump
        jump_time % What point in countdown does jump occur
        jump_flag % Whether to jump the offer
   
        
    end

    methods

        function self = RRow_Shifting_Tones(subject, varargin)
            self@RR1.RRow(subject, varargin{:});

        end

        function InitializeTask(self)
            self.taskName = 'RRow_Shifting_Tones';

            self.jump_flag = false;
            self.jump_prob = .25;
            self.jump_offers = [13 29];
            self.jump_val = [];
            self.jump_min = 3;
            self.jump_max = 8;
            
            InitializeTask@RR1.RRow(self)


        end


        function SetJump(self) % how much will the tone shift
            
            self.jump_val = randsample(self.jump_min:self.jump_max,1);
            jump_sign = randi(2) -1;
            if jump_sign
                self.jump_val = abs(self.jump_val);
            else
                self.jump_val = -abs(self.jump_val);
            end

            syms x
            assume(x >= 3);
            min_jump_time = solve(x + self.jump_val >= 3);
            max_jump_time = self.delay2reward - 3;
            self.jump_time = randsample(min_jump_time:max_jump_time,1);
             
        end

        % Process Zone
        % copied and pasted from RRow with minor changes

        function ProcessZone(self)

            self.Check_and_Step_Solar_arc();

            if ~isempty(self.last_transition)
                if toc(self.last_transition) < self.min_transition_time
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
                        if self.totalLaps == 0
                            % if animal is already at WZ when RunTask is executed
                            self.totalLaps = self.totalLaps + 1;
                        end
                        
                        if self.pastZone == self.curZone + 4 || self.pastZone == 0
                            % animal just entered or was already at offer zone when
                            % session started

                            self.tone_timer = tic;
                            self.delay2reward = self.offers(self.totalLaps, self.curZone);
                            %self.tones{self.delay2reward}.play(1); %play tone immediately upon entering WZ
                            self.WriteMsg(sprintf('ACCEPT: %d s to reward in WZ %d', ...
                                self.delay2reward, self.curZone));

                            %% SET SHIFTING TONES
                            if isbetween(self.delay2reward, self.jump_offers(1), self.jump_offers(2))
                                if rand <= self.jump_prob
                                    self.jump_flag = true;
                                    self.SetJump;
                                    self.WriteMsg(sprintf('JUMP: %d at %d s to reward', ...
                                        self.jump_val, self.jump_time));
                                end
                            end
                        end

                        if self.delay2reward < 0
                            self.delay2reward = self.delay2reward;

                        elseif self.jump_flag && self.delay2reward == self.jump_time && toc(self.tone_timer) > 1
                            self.delay2reward = self.delay2reward + self.jump_val;
                            self.WriteMsg(sprintf('TONE SHIFT: %d s to reward', ...
                                self.delay2reward));
                            self.tones{self.delay2reward}.play(1);
                            self.delay2reward = self.delay2reward - 1;
                            self.tone_timer = tic;
                            self.jump_flag = false;

                        elseif self.delay2reward == 0 % animal waited out reward
                            self.arduinoObject.FireFeeder(...
                                self.RR1_Feeder_Numbers(self.curZone), ...
                                self.nP(self.curZone));
                            self.WriteMsg(sprintf('REWARD: %d pellets in WZ %d.', ...
                                self.nP(self.curZone), self.curZone));
                            self.totalPellets = self.totalPellets + self.nP(self.curZone);
                            self.delay2reward = -1;  % -1 means already got reward
                            self.next_restaurant = mod(self.curZone,4) + 1;
                            self.jump_flag = false;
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
                            self.jump_flag = false;
                            self.WriteMsg(sprintf('QUIT: %d s to reward', self.delay2reward));
                            
                        end

                        if self.delay2reward > 0 && toc(self.tone_timer) > 1 % why do i need to make sure delay to reward is not positive?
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
                    end
            end

        end

    end
end