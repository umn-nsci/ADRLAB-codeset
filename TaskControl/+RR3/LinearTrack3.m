classdef LinearTrack3 < ADRLAB_Task

    properties (Constant)
        arduinoPort = 'COM3';
    end

    properties
        feederIDs = [4, 5, 7, 8] %updated for new maze bjs 10/25[8, 4, 5, 7];  % home, A B C
        feederX = [555, 409, 225, 367];
        feederY = [212, 448, 275, 51];
        feeder_radius = 60;
        feeder_names = {'Home','Tgt A','Tgt B','Tgt C'};

        nP = 2;
        nP_home = 1;
        food_at_ABC = true;

        polygonX = [420, 548, 557, 431, 446, 371, 356, 233, 224, 341, 330, 404];
        polygonY = [198, 172, 265, 291, 440, 452, 304, 315, 225, 204, 54, 41];
    end

    methods

        % constructor
        function self = LinearTrack3(subject, options)
            arguments
                subject

                options.useIntan = true;
                options.maxTime = 1800;
                options.homeDirectory = 'E:\';
                options.nP = 2;
                options.nP_home = 1;
            end

            self@ADRLAB_Task(subject, RR3.LinearTrack3.arduinoPort, options.useIntan);
            fprintf('Building Value Paradigm ');

            self.taskName = 'Value Paradigm';
            self.maxTime = options.maxTime;
            self.homeDirectory = options.homeDirectory;
            self.nP = options.nP;
            self.nP_home = options.nP_home;
            self.maxLaps = inf;

            self.FLAG_curZoneZeroReset = true;
        end

        function ReportParameters(self)
            fprintf('%s --- %s\n', self.SSN, self.taskName);
            fprintf('  max time = %d\n', self.maxTime);
            fprintf('  writing behavior to %s\n', self.homeDirectory);
            fprintf('  %d pellets / feeder\n', self.nP);
        end

        % initialize task
        function InitializeTask(self)
            InitializeTask@ADRLAB_Task(self); % initialize superclass [includes video]
            self.FLAG_write2display = true;

            % add video mask
            X = self.video.videoParms.Y;
            Y = self.video.videoParms.X;
            videoMask = inpolygon(X, Y, self.polygonX, self.polygonY);
            self.setVideoMask(videoMask);

            self.video.GetBaseFrame();
            self.video.videoParms.useLED = true;
            self.video.videoParms.areathresh = 0.0001;
            self.video.videoParms.level = 0.2;

            % zones
            for iZ = 1:length(self.feeder_names)
                self.addZone([self.feederX(iZ), self.feederY(iZ), self.feeder_radius], self.feeder_names{iZ});
            end

            self.ReportParameters();
        end

        % function TestFeeders(self)
        %     msg = sprintf('--- Fire Feeder %d', self.curZone);
        %     self.WriteMsg(msg);
        %     self.arduinoObject.FireFeeder(self.feederIDs, self.nP);
        % end


        function SessionStart(self)
            self.arduinoObject.FireFeeder(2,1);
        end
        
        function SessionClose(self)
            self.arduinoObject.FireFeeder(2,1);
        end

        function TriggerReward(self)
            msg = sprintf('--- Fire Feeder %d', self.curZone);
            self.WriteMsg(msg);
            self.arduinoObject.FireFeeder(self.feederIDs(self.curZone), self.nP);

            % increment counts
            self.totalPellets = self.totalPellets + self.nP;
            self.pastZone = self.curZone;
            self.feederFired = [self.feederFired; self.feederIDs(self.curZone)];

        end

        function TriggerReward_Home(self)
            msg = sprintf('--- Fire Feeder %d', self.curZone);
            self.WriteMsg(msg);
            self.arduinoObject.FireFeeder(self.feederIDs(self.curZone), self.nP_home);

            % increment counts
            self.totalPellets = self.totalPellets + self.nP_home;
            self.pastZone = self.curZone;
            self.feederFired = [self.feederFired; self.feederIDs(self.curZone)];


        end

        % process zone
        function ProcessZone(self)

            % we only care about new entries
            if (self.curZone == self.pastZone)
                return;
            end

            switch (self.curZone)
                case 0
                    self.curZone = self.pastZone;
                case 1 % home
                    if isnan(self.pastZone) || ismember(self.pastZone, 2:4)
                        self.TriggerReward_Home;
                        self.totalLaps = self.totalLaps + 1;
                        % self.lap = [self.lap; self.lap(end)+1];
                    end
                case {2,3,4}
                    if self.pastZone == 1
                        self.TriggerReward;
                        % self.lap = [self.lap; self.lap(end)];
                    end

            end
        end

        % close task - superclass OK

    end
end