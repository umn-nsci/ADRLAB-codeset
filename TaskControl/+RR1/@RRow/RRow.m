classdef RRow < ADRLAB_Task

    properties (Constant)
        RR1_Feeder_Numbers = '8A46';

        RR1_Arduino_Port = 'COM3';
        solar_arc_Arduino_Port = 'COM4';

        FeederTone = 1000; % Hz
        FeederToneIncrease = 175; %Hz
        ToneDuration = .1; % seconds
        fs = 192000; % Sampling frequency (Hz)
        ultimate_delay = 40;
        max_freq = 10000;
        solar_arc_n_steps = 105;
        first_restaurant = 1;
    end

    properties
        
        RR1_zoneNames = {...% was constant property 11/12/2024
            'WZ 1', 'WZ 2', 'WZ 3', 'WZ 4',...
            'OZ 1', 'OZ 2', 'OZ 3', 'OZ 4', ...
            'TZ'};

        RR1_zoneColors = {...% was constant property 11/12/2024
            [1 0 1 0.25], [1 0 1 0.25], [1 0 1 0.25], [1 0 1 0.25], ...
            [0 1 1 0.25], [0 1 1 0.25], [0 1 1 0.25], [0 1 1 0.25], ...
            [0 0 0 0]}

        RR1_zones = {...
            [538,405,60], ... % WZ 1
            [244,404,60], ... % WZ 2
            [242,131,60], ... % WZ 3
            [543,138,60], ... % WZ 4
            [476,348,50], ... % OZ 1
            [307,350,50], ... % OZ 2
            [308,194,50], ... % OZ 3
            [480,199,50], ... % OZ 4
            [360,240,1000]} % TZ

        min_transition_time = 0.150; % 100 ms
        %min_transition_time = 0;
        last_transition = [];

        behavDirectory
        videoDirectory
        intanDirectory

        useIntan

        max_laps = 150;
        max_delay;
        nP = [1 2 3 2]; % number pellets per restaurant
        nQuits = 0;
        nSkips = 0;

        delay2reward;  % in OZ = offer, in WZ counts down
        offers;  % list of offers provided (max_laps, nR);
        next_restaurant = 1;

        tone_timer;
        tones;

        zones;
        
        solar_arc_ArduinoObject;
        solar_arc_last_step_time;
        solar_arc_this_step_time;
        solar_arc_step_time;
        solar_arc_steps_taken;
    end

    methods

        function self = RRow(subject, varargin)

            useLED = true;
            useIntan = true;
            maxTime = 3600;
            max_delay = 40;
            nP = [1 2 3 2];

            process_varargin(varargin);

            set(0, 'DefaultFigureWindowStyle', 'normal'); % CRITICAL FOR TRACKING
            self@ADRLAB_Task(subject, RR1.RRow.RR1_Arduino_Port, useIntan);
            self.taskName = 'RRow';
            self.video.videoParms.useLED = useLED;

            % set directories
            ssn_dir = fullfile('D:\', self.SSN);
            if isfolder(ssn_dir)
                msg = input('This directory already exists. Do you want to overwrite? [y/n]', 's');
                switch msg
                    case 'y'
                        try
                        rmdir(ssn_dir, 's');
                        mkdir(ssn_dir);
                        catch
                            fprintf('could not remove directories... appending instead of overwriting\n');
                        end
                    case 'n'
                       % return;
                end
            else
                mkdir(ssn_dir);
            end

            intan_dir = fullfile('F:\', sprintf('R%d', subject));
            if ~isfolder(intan_dir)
                mkdir(intan_dir);
                fprintf('Making R%d dir in intan drive\n', subject);
            end
            
            
            self.maxTime = maxTime;  % will be 3600
            self.nP = nP;
            self.max_delay = max_delay;
            self.homeDirectory =  ssn_dir;
            self.behavDirectory = ssn_dir;
            self.videoDirectory =  ssn_dir;
            self.intanDirectory =  intan_dir;
            self.useIntan = useIntan;

            self.FLAG_write2display = true;
            self.next_restaurant = 1; % set first restaurant as next restaurant during initialization
            self.videoParmsLevel = .55;

            self.InitializeTask();

            fprintf('\n\nBuilding %s task: \n', self.taskName);
            fprintf('  max_delay = %d; max_time = %d\n', self.max_delay, self.maxTime);
            fprintf('  nP = '); fprintf('%d,', self.nP); fprintf('\n');
            fprintf('  saving behavioral data to %s\n', self.homeDirectory);
            fprintf('  Using Intan = %d.\n', useIntan);

            warning('self.curZone = self.pastZone if toc(last_transition) < min_transition (set back to 150 ms)');

        end

        function Build_Offers(self)
            rng('shuffle');  % randomizes the seed

            nRestaurants = length(self.nP);
            self.offers = nan(self.max_laps, nRestaurants);
            iD = 0;
            while iD < self.max_laps
                for iR = 1:nRestaurants
                    p = randperm(self.max_delay);
                    self.offers(iD + (1:self.max_delay),iR) = p;
                end
                iD = iD + self.max_delay;
            end
        end

        function Build_Tones(self)
            freq = logspace(log10(self.FeederTone), log10(self.max_freq), ...
                self.ultimate_delay);
            t = 0:1/self.fs:self.ToneDuration;
            x = sin(2*pi*freq'*t);
            for iD = 1:self.max_delay
                self.tones{iD} = audioplayer(x(iD,:),self.fs, 24);
            end
        end


        function InitializeTask(self)
            InitializeTask@ADRLAB_Task(self); % initialize superclass [includes video]

            % set zones
            for iZ = 1:length(self.RR1_zones)
                self.addZone(self.RR1_zones{iZ}, self.RR1_zoneNames{iZ});
            end

            % build parms
            self.Build_Offers();
            self.Build_Tones();
            self.Initialize_Solar_Arc_Arduino();
        end

        function Initialize_Solar_Arc_Arduino(self)
            W = warning; warning('off');
            fprintf('Initializing solar arc arduino: %s.\n', self.solar_arc_Arduino_Port);
            self.solar_arc_ArduinoObject = ArduinoFeederControl(...
                self.solar_arc_Arduino_Port, self, false);
            %self.solar_arc_last_step_time = nan;  
            
            self.solar_arc_step_time = self.maxTime/self.solar_arc_n_steps;
            warning(W);
            pause(0.5);
            self.solar_arc_ArduinoObject.SendChar('c');
            self.solar_arc_steps_taken = 0;
        end

        function Check_and_Step_Solar_arc(self)
            if ~get(self.ui_PauseButton, 'Value') && toc(self.solar_arc_last_step_time) > self.solar_arc_this_step_time % we're not paused
            %&& (etime(clock, self.solar_arc_last_step_time) > self.solar_arc_this_step_time)
               
                %fprintf('last step = %.3f\n', toc(self.solar_arc_last_step_time));
                self.solar_arc_ArduinoObject.SendChar('s');
               % self.solar_arc_last_step_time = clock;
                self.solar_arc_last_step_time = tic;
                self.solar_arc_this_step_time = self.solar_arc_step_time;
                self.WriteMsg('STEP solar arc');     
                self.arduinoObject.SendChar('B');
                self.solar_arc_steps_taken = self.solar_arc_steps_taken+1;
            end
        end

        function UnpauseMe(self)
            pausedTime = self.UnpauseMe@ADRLAB_Task();
            self.solar_arc_this_step_time = self.solar_arc_this_step_time + pausedTime;
        end

        function End_Tone(self)
            % silence is golden
        end

        function CloseTask(self)
            close all;
            R = self.saveobj; % final
            save(fullfile(self.homeDirectory, sprintf('%s_%s_object', ...
                self.SSN, self.taskName)), ...
                'R');

            % display task summary
            fprintf('%s on %s\n', self.SSN, self.taskName);
            fprintf('\t Session length: %.2f\n', self.maxTime);
            fprintf('\t Number of laps: %d\n', self.totalLaps);
            fprintf('\t Number of pellets: %d ( %.2f g)\n', self.totalPellets, self.totalPellets * self.pelletSize);
            fprintf('\t Number of skips: %d\n', self.nSkips);
            fprintf('\t Number of quits: %d\n', self.nQuits);
            
            self.solar_arc_ArduinoObject.SendChar('c');
            pause(.3);
            self.solar_arc_ArduinoObject.close();
            CloseTask@ADRLAB_Task(self)
        end

        function R = saveobj(self)
            R.SSN = self.SSN;
            R.taskName = self.taskName;
            R.useIntan = self.useIntan;
            R.first_restaurant = self.first_restaurant;
            R.RR1_zones = self.RR1_zones;
            R.RR1_zoneColors = self.RR1_zoneColors;
            R.zoneNames = self.zoneNames;
            R.zoneHash = self.zoneHash;
            R.IM0 = self.IM0;
            R.solar_arc_n_steps = self.solar_arc_n_steps;
            R.solar_arc_step_time = self.solar_arc_step_time;
            R.min_transition_time = self.min_transition_time;
            R.maxTime = self.maxTime;
            R.max_delay = self.max_delay;
            R.totalPellets = self.totalPellets;
            R.nP = self.nP;
            R.nQuits = self.nQuits;
            R.nSkips = self.nSkips;
            R.pelletSize = self.pelletSize;
            R.totalLaps = self.totalLaps;
            R.startTime = self.startTime;
            R.offers = self.offers;
            R.tones = self.tones;
            R.FeederTone = self.FeederTone;
            R.ToneDuration = self.ToneDuration;
            
        end
    end
end