classdef Gauntlet < ADRLAB_Task

    % STIM NOTES TODO
    % (1) Build stim timer - make sure can't double trigger
    % (2) Fire stim - write stim to behavior.txt, trigger stim
    % (3) trigger stim on attack if desired
    % (4) trigger stim on pause if desired
     
    properties
        % state control keys
        nextFeeder = nan;   % -1 means either, 1 or 2 - near or far
        
        % feeder control
        feederIDs = [8,4];  % 8 is at left (nextFeeder = 1); 4 is at right (nextFeeder = 2)
        nP = 1; %CCD changed to 1 (from 2) so consistent w RunGauntletRR4
        
        % robot attack information
        ROBOT;
        lapsPreAttack = Inf;  % if is Infinite, then today is not an attack day [15]
        nPerAttack_first = 5;
        nPerAttack_later = 25;        
        isAttackEnctr; % allows better attack balancing  - not really laps, but encounters
        totalAttackEnctr = 1;
        attacks = [];

        % stim control - allows stim at behavioral events TODO
        delay_to_stim = 0.5;  % sec
        delay_between_stims = 1; % sec
        n_stims = 1;
        arduino_stim_output_pin = 3; % COM3 pin output --> Intan TTL 5 for OpenEphys to listen to
        stim_timer 
        stim_trigger = "NONE"; % "pause", "attack"

        % start/stop
        arduino_startstop_output_pin = 3; % COM3 pin output for start/stop.        

        % endTaskRequested = false; % CCD added 2025-10-06
        % ui_EndButton = []; % CCD added 2025-10-06
        
    end
    
    methods
        % constructor
        function self = Gauntlet(subject, arduinoPort, useIntan, attackDay, varargin)
            fprintf('Building Gauntlet task: Robot present = %d.  Using Intan = %d.\n', attackDay, useIntan);          
            
            self@ADRLAB_Task(subject, arduinoPort, useIntan);
            
            self.taskName = 'Gauntlet';
            self.maxTime = 30;  % will be 3600
            self.homeDirectory = 'E:/';
            
            self.nextFeeder = nan;
                        
            if attackDay 
                self.ROBOT = RobotControl('COM4'); %CCD changed from COM6 10-01-2025
            end

            while ~isempty(varargin)
                self.(varargin{1}) = varargin{2};
                varargin= varargin(3:end);
            end
        end
        
        function InitializeTask(self)
            InitializeTask@ADRLAB_Task(self); % initialize superclass [includes video]
            
            % add video mask 
            % chngd values for flipped maze layout CCD 02-06-2023
            X = self.video.videoParms.Y;
            Y = self.video.videoParms.X;
            
            % UL----IL---------------IR------UR
            % |      |               |        |
            % |      |               |        |
            % |      |               |        |
            % |      |               |        |
            % |      |    ML___MR    |        |
            % |      |   /       \   |        |
            % |      |  /         \  |        |
            % |      | /           \ |        |
            % |      CL             CR        |
            % |                               |
            % LL-----------------------------LR
            UL = [227  39];
            UR = [623  41];
            LL = [205 427];
            LR = [620 433];
            IL = [305  39];
            IR = [534  43];
            ML = [364 235]; % was 361 245 CCD 2024-05-05
            MR = [470 236]; % was 478 249 CCD 2024-05-05
            CL = [313 319];
            CR = [521 321];
            
            vidMaskCornersX = [UL(1) LL(1) LR(1) UR(1) IR(1) CR(1) MR(1) ML(1) CL(1) IL(1)];
            vidMaskCornersY = [UL(2) LL(2) LR(2) UR(2) IR(2) CR(2) MR(2) ML(2) CL(2) IL(2)];
            videoMask = inpolygon(X, Y, vidMaskCornersX, vidMaskCornersY);
            self.setVideoMask(videoMask);
            
            % zones
            zoneNames = {'LeftFeeder', 'RightFeeder', ...
                'LeftArm', 'RightArm', ...
                'Gauntlet'};
            zones = {
                   [(IL(1) + UL(1))/2 (IL(2) + UL(2))/2 60], ...  % Left feeder %CCD 2024-01-18 increased from 50 to 60 
                   [(IR(1) + UR(1))/2 (IR(2) + UR(2))/2 60], ... % Right feeder %CCD 2024-01-18 increased from 50 to 60
                   {[UL(1) UL(1) CL(1) IL(1)], [UL(2) CL(2) CL(2) IL(2)]}, ... % Left arm
                   {[UR(1) UR(1) CR(1) IR(1)], [UR(2) CR(2) CR(2) IR(2)]}, ... % Right arm
                   {[LL(1) LR(1) LR(1) LL(1)], [LL(2) LR(2) min(ML(2),MR(2)) min(ML(2),MR(2))]} % Gauntlet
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
            % self.AddEndTaskButton();  %CCD added 2025-10-06
            
            % ADR / JGP 2026-06-18
            self.Build_Stim_Timer();

            % %------START: CCD added 2025-10-06-------
            % function AddEndTaskButton(self)
            %     if isempty(self.statusFig) || ~ishandle(self.statusFig)
            %         return;
            %     end
            % 
            %     if ~isempty(self.ui_PauseButton) && ishandle(self.ui_PauseButton)
            %         p = self.ui_PauseButton.Position;     
            %         parent = self.ui_PauseButton.Parent; 
            %         self.ui_EndButton = uicontrol(parent, ...
            %             'Style','pushbutton', ...
            %             'String','End Task', ...
            %             'Units', self.ui_PauseButton.Units, ...
            %             'Position', [p(1)+p(3)+10, p(2), p(3), p(4)], ...
            %             'Callback', @(src,evt) self.EndTaskButtonPushed(src,evt), ...
            %             'TooltipString','Immediately request a clean end to this session.');
            %     end
            % end
            % function EndTaskButtonPushed(self, src, ~)
            %     self.endTaskRequested = true;
            %     if ishandle(src)
            %         src.String = 'Ending…';
            %         try src.BackgroundColor = [1 0.5 0.5]; end 
            %         src.Enable = 'off';
            %     end
            %     self.WriteMsg('USER: End Task requested.');
            % end
            % %------END: CCD added 2025-10-06-------
        
        end

        function Build_Stim_Timer(self)  
            self.stim_trigger = upper(self.stim_trigger);
            switch self.stim_trigger
                case "NONE"
                    self.stim_timer = timer(TimerFcn=@(varargin)[], Name="Stim empty");
                case "PAUSE"
                    error("Not yet implemented.\n");
                    self.stim_timer = timer(...
                        TimerFcn=@self.Fire_stim, ...
                        ExecutionMode="singleShot", ...
                        Name="Stim(Pause) timer");                    
                case "ATTACK"
                    self.stim_timer = timer(...
                        TimerFcn=@self.Fire_stim, ...
                        StartDelay=self.delay_to_stim, ...
                        Period=self.delay_between_stims, ...
                        TasksToExecute=self.n_stims, ...
                        ExecutionMode="fixedRate", ...
                        Name="Stim(Attack) timer");
                otherwise
                    error("Unknown stim trigger: %s\n", self.stim_trigger)
            end
        end

        function SessionStart(self)
            self.arduinoObject.FireFeeder(self.arduino_startstop_output_pin);
        end

        function SessionEnd(self)
            self.arduinoObject.FireFeeder(self.arduino_startstop_output_pin);
        end

        function Fire_stim(self) 
            self.arduinoObject.FireFeeder(self.arduino_stim_output_pin);
        end

        function CloseTask(self)
            if ~isempty(self.ROBOT)
                self.ROBOT.close();
            end
            CloseTask@ADRLAB_Task(self); % initialize superclass [includes video
        end
    end
    
end