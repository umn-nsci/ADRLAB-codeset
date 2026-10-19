classdef LR0 < ADRLAB_Task

    properties (Constant)
        arduinoPort = 'COM3';
    end

    properties
        feeder_ID = struct("center", 6, "left", 4, "right", 8);
        nP = 1;

        locations = struct( ...
            "SOM", [574 216], ...
            "CP", [266 236], ...
            "LF", [353 363], ...
            "RF", [322 095]);
        location_radius = 30;

        mask = struct( ...
            "UL", [293  87], ...
            "UR", [281 366], ...
            "LL", [592 364], ...
            "LR", [591  91]);

        next_zone_target = 1; % SOM

        contingency = "BOTH"; % "LEFT", "RIGHT"
        yes_fire_center_feeder = false;
    end

    methods

        % constructor
        function self = LR0(subject, contingency, options)
            arguments
                subject (1,1) double;
                contingency (1,1) string {mustBeMember(contingency, ["LEFT", "RIGHT", "BOTH"])};

                options.useIntan = true;
                options.maxTime = 1800;
                options.homeDirectory = 'E:\';
                options.nP = 2;                
            end

            self@ADRLAB_Task(subject, RR2.LR0.arduinoPort, options.useIntan);
            fprintf('Building RR2.LR0 task. ');
            
            self.taskName = 'LR0';
            self.maxTime = options.maxTime;
            self.homeDirectory = options.homeDirectory;
            self.nP = options.nP;
            self.maxLaps = inf;

            self.videoParmsLevel = .6;

            self.contingency = contingency;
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
            vidMaskCornersX = [self.mask.UL(1), self.mask.UR(1), self.mask.LR(1), self.mask.LL(1)];
            vidMaskCornersY = [self.mask.UL(2), self.mask.UR(2), self.mask.LR(2), self.mask.LL(2)];
            videoMask = inpolygon(X, Y, vidMaskCornersX, vidMaskCornersY);
            self.setVideoMask(videoMask);

            % zones
            for iZN = string(fieldnames(self.locations))'
                self.addZone([self.locations.(iZN)(1) self.locations.(iZN)(2), self.location_radius], 'iZN');
            end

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
                case 1 % SOM
                    if (self.next_zone_target==1)       
                        if self.yes_fire_center_feeder
                            self.WriteMsg('--- Fire CENTER Feeder');
                            self.arduinoObject.FireFeeder(self.feederIDs(self.feeder_ID.center), self.nP);
                            self.totalPellets = self.totalPellets + self.nP;
                        end
                        self.totalLaps = self.totalLaps + 1;
                        self.next_feeder = 2;
                    end
                case 2 % CP
                    if (self.next_zone_target==2)
                        self.next_feeder = 3;
                    end
                case 3 % LF
                    if (self.next_zone_target==3) 
                        if (member(self.contingency, ["LEFT", "BOTH"]))
                            self.WriteMsg('--- Fire LEFT Feeder');
                            self.arduinoObject.FireFeeder(self.feederIDs(self.feeder_ID.left), self.nP);
                            self.totalPellets = self.totalPellets + self.nP;
                            self.yes_fire_center_feeder = true;
                        else
                            self.WriteMsg('--- Error LEFT Feeder');
                            self.yes_fire_center_feeder = false;                            
                        end
                        self.next_feeder = 1;
                    end
                case 4 % RF
                    if (self.next_zone_target==3)
                        if (member(self.contingency, ["RIGHT", "BOTH"]))
                            self.WriteMsg('--- Fire RIGHT Feeder');
                            self.arduinoObject.FireFeeder(self.feederIDs(self.feeder_ID.right), self.nP);
                            self.totalPellets = self.totalPellets + self.nP;
                            self.yes_fire_center_feeder = true;
                        else
                            self.WriteMsg('--- Error RIGHT Feeder');
                            self.yes_fire_center_feeder = false;
                        end
                        self.next_feeder = 1;
                    end
            end
        end

        function SessionStart(self) 
            self.arduinoObject.SendChar('2')
        end

        function SessionClose(self) 
            self.arduinoObject.SendChar('2')
        end        

    end
end