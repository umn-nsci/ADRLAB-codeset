% ROBOGATOR ZONE PROCESS CODE
% process zone
function ProcessZone(self)
if (self.curZone == self.pastZone)
    return;
end

switch (self.curZone)
    case 0
        self.curZone = self.pastZone;
    case 1 % Nest zone
        if isnan(self.nextFeeder) || self.nextFeeder == 1 % feeder 1 is next
            
            % GOT FOOD AT NEST (state 1)
            self.WriteMsg('--- Fire Feeder 1!');
            self.arduinoObject.FireFeeder(self.feederIDs(1), self.nP);
            % increment counts
            self.totalPellets = self.totalPellets + self.nP;
            self.totalLaps = self.totalLaps + 1;
            % next state
            self.nextFeeder = 2;            
            
        end
    case 2 % Far feeder zone
        if isnan(self.nextFeeder) || self.nextFeeder == 2 % feeder 2 is next
            
            % GOT FOOD AT NEST (state 1)
            self.WriteMsg('--- Fire Feeder 2!');
            self.arduinoObject.FireFeeder(self.feederIDs(2), self.nP);
            % increment counts
            self.totalPellets = self.totalPellets + self.nP;
            % next state
            self.nextFeeder = 1;            
            
        end
    case 3  % robot danger zone
        if (self.pastZone == 4) % outbound
            self.totalAttackEnctr = self.totalAttackEnctr + 1;
            if self.isAttackEnctr(self.totalAttackEnctr)
                self.attacks(end+1) = self.t;
                fprintf(2, 'ROBOT ATTACK!\n');
                if ~isempty(self.ROBOT)
                    self.WriteMsg('ROBOT ATTACKS!');
                    self.ROBOT.runRobot('FBB', 1); % out for 1s, back for 2
                else
                    warning('Robot not present.');
                end
            end
        end
    case 4 % nest to robot (and back)        
    case 5 % robot to far feeder (and back)
end