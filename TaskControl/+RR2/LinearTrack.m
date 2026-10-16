classdef LinearTrack < ADRLAB_Task

    properties (Constant)
        arduinoPort = 'COM3';
    end

    properties
        next_feeder = nan;

        feederIDs = [8,4];
        nP = 1;

        F1 = [360, 45];
        F2 = [370, 400];

        UL = [286,23]; UR = [433,21];
        LL = [299,430]; LR = [441,428];
        feeder_radius = 30;
    end

    methods

        % constructor
        function self = LinearTrack(subject, options)
            arguments
                subject

                options.useIntan = true;
                options.maxTime = 1800;
                options.homeDirectory = 'E:\';
                options.nP = 2;
            end

            self@ADRLAB_Task(subject, RR2.LinearTrack.arduinoPort, options.useIntan);
            fprintf('Building RR2.LinearTrack. ');

            self.taskName = 'LinearTrack';
            self.maxTime = options.maxTime;
            self.homeDirectory = options.homeDirectory;
            self.nP = options.nP;
            self.maxLaps = inf;

            self.next_feeder = nan;

            % CMG EDIT
            self.videoParmsLevel = .6;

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
            vidMaskCornersX = [self.UL(1), self.UR(1), self.LR(1), self.LL(1)];
            vidMaskCornersY = [self.UL(2), self.UR(2), self.LR(2), self.LL(2)];
            videoMask = inpolygon(X, Y, vidMaskCornersX, vidMaskCornersY);
            self.setVideoMask(videoMask);

            % zones
            self.addZone([self.F1(1) self.F1(2) self.feeder_radius], 'F1');
            self.addZone([self.F2(1) self.F2(2) self.feeder_radius], 'F2');

            self.ReportParameters();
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
                case {1,2}
                    if isnan(self.next_feeder) || self.next_feeder == self.curZone % curZone is next
                        msg = sprintf('--- Fire Feeder %d', self.curZone);
                        self.WriteMsg(msg);
                        self.arduinoObject.FireFeeder(self.feederIDs(self.curZone), self.nP);

                        % increment counts
                        self.totalPellets = self.totalPellets + self.nP;
                        self.totalLaps = self.totalLaps + 1;

                        % next state
                        self.next_feeder = rem(self.curZone,2) + 1;
                    end
            end
        end
        function SessionStart(self) %bjs added 10/25
            self.arduinoObject.SendChar('2')
        end

        function SessionClose(self) %bjs added 10/25
            self.arduinoObject.SendChar('2')
        end
        % close task - superclass OK

    end
end