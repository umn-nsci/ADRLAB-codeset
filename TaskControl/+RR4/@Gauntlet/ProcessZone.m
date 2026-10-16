% GAUNTLET ROBOT-ATTACK ZONE PROCESS CODE
% process zone
function ProcessZone(self)
if (self.curZone == self.pastZone)
    return;
end

switch (self.curZone)
    case 0
        self.curZone = self.pastZone;

    case {1,2} % Feeder (1=Left, 2=Right
        if isnan(self.nextFeeder) || self.nextFeeder == self.curZone % feeder is next
            self.WriteMsg(sprintf('--- Fire Feeder %d!', self.curZone));
            self.arduinoObject.FireFeeder(self.feederIDs(self.curZone), self.nP);
            % increment counts
            self.totalPellets = self.totalPellets + self.nP;
            self.totalLaps = self.totalLaps + 1;
            % next state
            self.nextFeeder = 3-self.curZone; % 3-2 = 1; 3-1 = 2
        end

    case {3,4} % arms left and right
        % check for pause - TODO        

    case 5  % robot danger zone
        self.totalAttackEnctr = self.totalAttackEnctr + 1;
        if self.isAttackEnctr(self.totalAttackEnctr)
            self.attacks(end+1) = self.t;
            fprintf(2, 'ROBOT ATTACK!\n');
            if ~isempty(self.ROBOT)

                self.WriteMsg('ROBOT ATTACKS!');
                if self.pastZone == 3
                    self.ROBOT.runRobot('L', 1); % out for 1s, back for 2, 0.75 changed to 0.25 10-01-2025
                elseif self.pastZone == 4
                    self.ROBOT.runRobot('R', 1);
                end

                % check for stim on attack
                if strcmp(self.stim_trigger, "ATTACK")
                    self.stim_timer.start();
                end

            else
                warning('Robot not present.');
            end
        end
end