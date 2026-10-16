classdef ADRLAB_Task < handle

    properties
        taskName
        homeDirectory

        video % for tracking
        IM0 % base image for display
        zoneNames
        zoneHash

        behaviorFP

        statusFig
        timeDisp
        lapDisp
        pellDisp
        statDisp

        SSN

        arduinoObject % for feeder control

        maxTime
        maxPellets
        maxLaps
        pelletSize = 0.045  % g

        videoParmsLevel = 0.75; % works for RR4

        t
        curZone
        pastZone
        totalPellets
        totalLaps
        startTime
        zoneIn %bjs 2/25
        feederFired %bjs 2/25
        lap %bjs 4/25

        FLAG_curZoneZeroReset = false; % if true sets curzone to pastzone when curzone==0
        FLAG_write2display = false;
        FLAG_allowPause = true;
        ui_PauseButton = []; % gets set to ui pause button - pause stops time counter
    end

    methods
        % constructor
        function self = ADRLAB_Task(subject, arduinoComPort, useIntan)

            self.taskName = 'base';
            self.homeDirectory = pwd;

            self.SSN = sprintf('R%03d-%s', subject, datestr(now, 'yyyy-mm-dd'));
            self.video = ADRLAB_Video();

            self.zoneNames = {};
            self.zoneHash = {};

            fprintf('Initialize feeder arduino: %s [%d]\n', arduinoComPort, useIntan);
            W = warning; warning('off');
            self.arduinoObject = ArduinoFeederControl(arduinoComPort, self, useIntan);
            warning(W);

            self.maxTime = 30;   % default to 30s
            self.maxPellets = Inf;
            self.maxLaps = Inf;
            self.zoneIn = [];
            self.feederFired = []; %bjs 2/25
            self.lap = 1; %bjs 2/25
            self.t = nan;
        end

        % initialize video
        % initialize task
        function InitializeTask(self)

            rng('shuffle');  % randomizes the seed

            behaviorFN = sprintf('%s-%s-behavior.txt', self.SSN, self.taskName);
            
            % CHECK IF behavior file exists - WARN - ADR 2026 06 18
            if exist(fullfile(self.homeDirectory, behaviorFN), "FILE")
                fprintf('Behavior file %s exists in directory %s.\n', ...
                    behaviorFN, self.homeDirectory);
                assert(OK_to_continue());
            end

            self.InitializeVideo();
            self.InitializeStatusDisplay();

            self.behaviorFP = fopen(fullfile(self.homeDirectory, behaviorFN),'wt');
            if self.behaviorFP<0
                fprintf('Cannot open %s.\n', behaviorFN);
            else
                fprintf('Writing behavior data to << %s >>.\n', behaviorFN);
            end
        end

        function saveParms(self, fn, varargin)
            parms.zoneNames = self.zoneNames;
            parms.zoneHash = self.zoneHash;
            parms.videoParms = self.video.videoParms;
            for iV = 1:length(varargin)
                parms.(inputname(iV+2)) = varargin{iV};
            end
            fprintf('Saving parms to %s.\n', fn);
            save(fullfile(self.homeDirectory, fn), 'parms'),
        end

        % set video mask
        function setVideoMask(self, mask)
            if nargin==1
                fprintf('Task Control(%s): no video mask\n', self.taskName);
                self.video.videoParms.mask = [];
            else
                assert(all(size(mask)==size(self.video.videoParms.X)))
                fprintf('Task Control(%s): set video mask\n', self.taskName);
                self.video.videoParms.mask = mask;
            end
        end

        % run task: WriteMsg
        % ADR 2025-07-14 changed to use toc(self.video.videoParms.startTime)
        % ADR 2025-07-15 changed to take t as input, but to default to toc()
        function WriteMsg(self, msg, t)
            if nargin==2,  t = toc(self.video.videoParms.startTime); end
            if ~isempty(self.behaviorFP)
                fprintf(self.behaviorFP, '%.5f: %s\n', t, msg);
            end
            if isempty(self.behaviorFP) || self.FLAG_write2display
                fprintf('%.5f: %s\n', t, msg);
            end
        end

        function ProcessZone(self)
        end

        function EnterZone(self, iZ)
            self.WriteMsg(sprintf('Enter Zone %.0f.', iZ), self.t);
            self.zoneIn = [self.zoneIn; self.curZone];
            if iZ == 1
                self.lap = [self.lap;self.lap(end)+1];
            else
                self.lap = [self.lap;self.lap(end)];
            end
        end

        function ExitZone(self, iZ)
            self.WriteMsg(sprintf('Exit Zone %.0f.', iZ), self.t);
            % self.lap = [self.lap;self.lap(end)+1];
        end

        function iZ = inZone(self, x,y)
            % provide x and y coordinates
            if isnan(x+y), iZ = nan; return; end
            for iZ = 1:length(self.zoneHash)
                if self.zoneHash{iZ}(ceil(y),ceil(x))
                    return;
                end
            end
            iZ = 0;
        end

        % end task
        function CloseTask(self)
            if self.behaviorFP>0
                fclose(self.behaviorFP);
            end
            self.End_Tone;
            self.arduinoObject.close();

            self.video.CloseVideoFP();
            self.video.CloseTrackingFP();
            self.video.StopCamera();
        end

        function End_Tone(self)
            Fs = 14000;                                     % Sampling Frequency
            tonetime  = linspace(0, .5, Fs);                        % One Second Time Vector
            w = 2*pi*1000;                                  % Radian Value To Create 1kHz Tone
            s = sin(w*tonetime);                                   % Create Tone
            sound(s, Fs);
        end

        function SessionStart(self)
        end

        function SessionClose(self)
        end

        function PauseMe(self)
            disp('Pausing...');
            self.ui_PauseButton.String = 'Continue';
            self.ui_PauseButton.BackgroundColor = [1 0.5 0.5];
            self.ui_PauseButton.UserData = self.t;
            self.WriteMsg('PAUSED experiment.');
        end

        function pausedTime = UnpauseMe(self)
            disp('Continuing...');
            self.ui_PauseButton.String = 'Pause';
            self.ui_PauseButton.BackgroundColor = [0.94 0.94 0.94];
            pausedTime = self.t - self.ui_PauseButton.UserData;
            self.maxTime = self.maxTime + pausedTime;
            self.WriteMsg(sprintf('CONTINUING experiment. Added %.2f s to maxTime.', pausedTime));
            self.ui_PauseButton.UserData = [];
        end

    end

    methods (Static)
        function PauseButtonToggled(~,~,self)
            if self.ui_PauseButton.Value % -> pause
                self.PauseMe();
            else
                self.UnpauseMe();
            end
        end
    end

end


