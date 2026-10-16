classdef Robogator < ADRLAB_Task
     
    properties
        % state control keys
        nextFeeder = -1   % -1 means either, 1 or 2 - near or far
        
        % feeder control
        feederIDs = [8,4];  % 8 is at nest (nextFeeder = 1); 4 is at robot (nextFeeder = 2)
        nP = 2;
        
        % robot attack information
        ROBOT;
        lapsPreAttack = Inf;  % if is Infinite, then today is not an attack day [15]
        nPerAttack_first = 5;
        nPerAttack_later = 25;        
        isAttackEnctr; % allows better attack balancing  - not really laps, but encounters
        totalAttackEnctr = 1;
        attacks = [];
        
    end
    
    methods
        % constructor
        function self = Robogator(subject, arduinoPort, useIntan, attackDay)
            fprintf('Building Robogator task: Robot present = %d.  Using Intan = %d.\n', attackDay, useIntan);          
            
            self@ADRLAB_Task(subject, arduinoPort, useIntan);
            
            self.taskName = 'Robogator';
            self.maxTime = 30;  % will be 3600
            self.homeDirectory = 'E:/';
            
            self.nextFeeder = nan;
                        
            if attackDay 
                self.ROBOT = RobotControl('COM6');
            end
        end
        
        function InitializeTask(self)
            InitializeTask@ADRLAB_Task(self); % initialize superclass [includes video]
            
            % add video mask 
            % chngd values for flipped maze layout CCD 02-06-2023
            X = self.video.videoParms.Y;
            Y = self.video.videoParms.X;
            vidMaskCornersX = [580 662 435 505 393 318 249 165];
            vidMaskCornersY = [004 079 289 355 444 383 439 357];
            videoMask = inpolygon(X, Y, vidMaskCornersX, vidMaskCornersY);
            self.setVideoMask(videoMask);
            
            % zones
            zoneNames = {'NestFeeder', 'FarFeeder', ...
                'RobotAttackZone', ...
                'Nest2Robot', 'Far2Robot'};
            zones = {
                   [249 367 47], ...  % Nest
                   [574 096 036], ... % Far
                   {[358 402 492 443], [178 132 236 271]}, ... % Robot danger!
                   {[237 161 457 369], [447 363 259 169]}, ... % Nest-Robot
                   {[350 437 581 662], [188 280 012 072]} % Robot-Far feeder
                }; 
            for iZ = 1:length(zones)
                self.addZone(zones{iZ}, zoneNames{iZ});
            end
            
            % select attack laps - if is larger than length of laps,
            % defaults to p(atk) 
            maxAttackEnctrs = 1000;            
            self.isAttackEnctr = false(maxAttackEnctrs,1); % fill with false
            if isfinite(self.lapsPreAttack)
                self.isAttackEnctr(self.lapsPreAttack + randi(self.nPerAttack_first)) = true;
                for iL = (self.lapsPreAttack + self.nPerAttack_first):self.nPerAttack_later:maxAttackEnctrs
                    self.isAttackEnctr(iL + randi(self.nPerAttack_later)) = true;
                end
            end
            
            self.totalAttackEnctr = 0;
            
        end
        
        function CloseTask(self)
            if ~isempty(self.ROBOT)
                self.ROBOT.close();
            end
            CloseTask@ADRLAB_Task(self); % initialize superclass [includes video
        end
    end
    
end