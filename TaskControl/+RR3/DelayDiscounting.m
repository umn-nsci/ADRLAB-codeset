classdef DelayDiscounting < RR3.BJS_Task

    properties (Constant)
        arduinoPort = 'COM3'

        % ===============
        % | 6    5    9 |
        % |             |
        % | 2         3 |
        % |             |
        % | 7    4   10 |
        % |             |
        % | 8    1   11 |
        % ===============
        % flow is 1 -> 4 -> 5 -> (6 or 9)
        %         6 -> 2 -> 7 -> 8 -> 1
        %         9 -> 3 -> 10 -> 11 -> 1
        zones = {...
            {[560,497,492,555],[273,277,188,188]},... % 1 home
            {[458,285,267,468],[473,455,401,388]},...% 2 left feeder
            {[452,261,286,434],[77,78,33,29]},...% 3 right feeder
            {[503,267,273,504],[289,298,169,164]},... % 4 stem
            {[259,186,185,254],[399,383,113,79]},...% 5 choice point
            {[276,196,186,268],[458,469,381,398]},...% 6 left top corner
            {[450,292,293,442],[450,458,409,398]},...% 7 left feeder but after reward??
            {[556,467,482,588],[453,465,289,289]},...% 8 bottom left
            {[226,184,193,265],[83,110,315,11]},...% 9 top right corner
            {[452,261,286,434],[77,78,33,29]},...% 10 right feeder but after reward?
            {[558,464,444,537],[174,167,8,18]},... % 11 bottom right corner
            };

        videoMaskX = [];
        videoMaskY = [];
    end

    properties
        feederID = struct(LEFT = 4, RIGHT = 8);
        feederX = [708, 660];
        feederY = [190,425];
        feeder_radius = 60;
        feeder_names = ["LEFT", "RIGHT"];

        World; % structure defining delay world consequences
        min_delay = 1;
        max_delay = 45;

        DD; % current_delay on delayed_side
        count_down_delay; % counting down the delay
        count_down_timer; % 1s timer

        tones; % tones object
    end

    methods
        %constructor
        function self = DelayDiscounting(subject, World, options)
            arguments
                subject
                World
                options.useIntan = true;
                options.maxTime = 1800;
                options.homeDirectory = 'E:\';
            end

            self@RR3.BJS_Task(subject, RR3.DelayDiscounting.arduinoPort, options.useIntan)
            fprintf('Building DD Paradigm\n');

            self.taskName = 'Delay Discounting';
            self.maxTime = options.maxTime;
            self.homeDirectory = options.homeDirectory;
            self.maxLaps = inf;

            self.World = World;

            self.DD = World.delay;

            self.zoneNames = ["Start", "LEFT", "RIGHT", "STEM", "CP", "TL", "BL", "BBL", "TR", "BR", "BBR"];

        end

        function ReportParameters(self)
            fprintf('%s --- %s\n',self.SSN,self.taskName);
            fprintf(' max time = %d\n',self.maxTime);
            fprintf(' writing behavior to %s\n',self.homeDirectory);
            disp(self.World);
        end

        %initialize task
        function InitializeTask(self)
            InitializeTask@RR3.BJS_Task(self);
            self.FLAG_write2display = true;
            self.FLAG_curZoneZeroReset = true;

            %add video mask
            X = self.video.videoParms.Y;
            Y = self.video.videoParms.X;

            if ~isempty(self.videoMaskX)
                videoMask = inpolygon(X,Y,self.videoMaskX, self.videoMaskY);
                self.setVideoMask(videoMask)
            end

            self.video.GetBaseFrame();
            self.video.videoParms.useLED = true;
            self.video.videoParms.areathresh = 0.0001;
            self.video.videoParms.level = 0.2;

            for iZ = 1:length(self.zones)
                self.addZone(self.zones{iZ}, self.zoneNames{iZ});
            end

            self.tones = RR3.Tones(self.max_delay);
            self.ReportParameters();
        end

        function SessionStart(self)
            self.arduinoObject.FireFeeder(self.INTAN_SIGNAL,1);
        end

        function SessionClose(self)
            self.arduinoObject.FireFeeder(self.INTAN_SIGNAL,1);
        end

        function TriggerReward(self, feederID, nP)
            msg = sprintf('--- Fire Feeder %d', self.curZone);
            self.WriteMsg(msg);
            self.arduinoObject.FireFeeder(feederID, nP);

            %increment counts
            self.totalPellets = self.totalPellets + nP;
            self.pastZone = self.curZone;
            self.feederFired = [self.feederFired; feederID];
        end

        function ProcessZone(self)

            function ProcessFeederSite(side, prevZone, nextZone)
                W = self.World;
                if self.pastZone == prevZone  % proceeding correctly
                    if W.delayed_side == side
                        self.count_down_delay = self.DD;
                    else
                        self.count_down_delay = 1;
                    end
                    self.count_down_timer = tic;
                end

                if toc(self.count_down_timer) > 1
                    if self.count_down_delay > 0
                        self.tones.PlayTone(self.count_down_delay);   % NEED TO DO
                        self.WriteMsg(sprintf('%s %d s to reward', side, self.count_down_delay));
                        self.count_down_delay = self.count_down_delay - 1;
                        self.count_down_timer = tic;
                    else % done counting down
                        self.WriteMsg(sprintf('%s Food fed %d pellet(s)', side, W.nP.(side)));
                        self.TriggerReward(self.feederID.(side), W.nP.(side));
                        self.totalPellets = self.totalPellets + W.nP.(side);
                        self.DD = self.DD + W.d.(side);
                        if self.DD < self.min_delay, self.DD = self.min_delay; end
                        if self.DD > self.max_delay, self.DD = self.max_delay; end
                        self.curZone = nextZone;
                    end
                end
            end

            switch (self.curZone)
                case 1 %home
                    if isnan(self.pastZone) || ismember(self.pastZone,2:11)
                        self.totalLaps = self.totalLaps + 1;
                    end
                case 2 % left feeder
                    if ismember(self.pastZone, [6,2])
                        ProcessFeederSite("LEFT", 6, 7);
                    else
                        self.curZone = self.pastZone;
                    end                    
                case 3 %right feeder
                    if ismember(self.pastZone, [9,3])
                        ProcessFeederSite("RIGHT", 9, 10);
                    else
                        self.curZone = self.pastZone; 
                    end                    
                case 4 % stem
                    if ~ismember(self.pastZone, [1,4]), self.curZone = self.pastZone; end
                case 5 % choice point
                    if ~ismember(self.pastZone, [4,5]), self.curZone = self.pastZone; end
                case 6 % top left corner
                    if ~ismember(self.pastZone, [5,6]), self.curZone = self.pastZone; end
                case 8 % bottom left corner
                    if ~ismember(self.pastZone, [2, 7, 8]), self.curZone = self.pastZone; end
                case 9 % top right corner
                    if ~ismember(self.pastZone, [5,9]), self.curZone = self.pastZone; end
                case 11 % bottom right feeder
                    if ~ismember(self.pastZone, [3, 10, 11]), self.curZone = self.pastZone; end
            end
        end

       
        function output = saveobj(self)
            output.SSN = self.SSN;
        end

    end
end

