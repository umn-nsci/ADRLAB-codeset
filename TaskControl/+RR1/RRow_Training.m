classdef RRow_Training < RR1.RRow
    % Restaurant Row training phase 0. No offer zones, and wait zones
    % immediately trigger pellets (no delay time)

    properties
        % TP0_zones = {[508 367 100]; ... % WZ1
        %     [217 369 100]; ... % WZ2
        %     [218 102 100]; ... % WZ3
        %     [508 102 100]; ... % WZ4
        %     [360 240 1000]}; % TZ
        TP0_zones = { [519, 390, 100]; ...
            [253, 393, 100]; ...
            [269, 156, 100]; ...
            [531, 149, 100]; ...
            [360 240, 1000]};

        TP0_zoneNames = {'WZ1', 'WZ2', 'WZ3', 'WZ4', 'TZ'};
    end

    methods
        function self = RRow_Training(subject, varargin)
            self@RR1.RRow(subject, varargin{:});
        end

        function InitializeTask(self)
            self.taskName = 'RRow_Training';
            self.RR1_zones = self.TP0_zones;
            self.RR1_zoneNames = self.TP0_zoneNames;

           InitializeTask@RR1.RRow(self)
        end

        function ProcessZone(self)

            self.Check_and_Step_Solar_arc();

            switch self.curZone
                case 0
                    self.curZone = self.pastZone;
                case {1, 2, 3, 4}
                    if self.next_restaurant == self.curZone
                        % can get food here
                        
                        if ismember(self.pastZone, [5,0]) % specific to TP0
                            % animal just entered
                            if self.curZone == self.first_restaurant
                                self.totalLaps = self.totalLaps + 1;
                            end
                            
                            self.tones{1}.play(1);
                       
                            self.arduinoObject.FireFeeder(...
                                self.RR1_Feeder_Numbers(self.curZone), ...
                                self.nP(self.curZone));
                            
                            
                            self.WriteMsg(sprintf('REWARD: %d pellets in WZ %d.', ...
                                self.nP(self.curZone), self.curZone));
                            self.totalPellets = self.totalPellets + self.nP(self.curZone);
                            self.next_restaurant = mod(self.curZone,4) + 1;
                        end
                    end
            end
            
        end
    end
end
