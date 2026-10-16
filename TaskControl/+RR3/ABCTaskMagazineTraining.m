classdef ABCTaskMagazineTraining < RR3.ABCTask

    properties (Constant)
        FeederTone = 1000; % Hz
        FeederToneIncrease = 175; %Hz
        ToneDuration = .1; % seconds
        fs = 192000; % Sampling frequency (Hz)
    end

    properties
        walk  % maxLaps x 3 of p(R)
        next_reward % 1 = at home, % 2 = elsewhere, 0 = home next no food
        startTone
        tones;
        nTones = 10;
    end

    methods

        % constructor
        function self = ABCTaskMagazineTraining(subject, walk, options)
            arguments
                subject
                walk

                options.useIntan = true;
                options.maxTime = 1800;
                options.homeDirectory = 'E:\';
                options.nP = 2;
                options.nP_home = 1;
            end

            self@RR3.ABCTask(subject, useIntan=options.useIntan, maxTime=options.maxTime, homeDirectory=options.homeDirectory, nP=options.nP, nP_home=options.nP_home);
            fprintf('Building ABC Task ');

            self.taskName = 'ABC Task';

            if ischar(walk)
                assert(exist(walk, "file"));
                load(walk, walk);
            end
            self.maxLaps = size(walk,1);
            assert(size(walk,2) == 3);
            assert(all(walk(:) >= 0 & walk(:) <= 1));
            self.walk = walk;

            self.next_reward = 1;
        end

        function InitializeTask(self)
            self.Build_Tones;
            InitializeTask@RR3.ABCTask(self); % initialize superclass [includes video]
            self.Start_Tone;
        end

        function Start_Tone(self)
            Fs = 14000;                                     % Sampling Frequency
            t  = linspace(0, .5, Fs);                        % One Second Time Vector
            w = 2*pi*1000;                                  % Radian Value To Create 1kHz Tone
            s = sin(w*t);                                   % Create Tone
            sound(s, Fs);
        end

        function Build_Tones(self)
            freq = self.FeederTone:self.FeederToneIncrease:self.FeederTone + ...
                (self.FeederToneIncrease * (self.nTones-1));
            t = 0:1/self.fs:self.ToneDuration;
            x = sin(2*pi*freq'*t);
            for iD = 1:self.nTones
                self.tones{iD} = audioplayer(x(iD,:),self.fs, 24);
            end
        end

        function Play_Tone(self,key)
            switch(key)
                case "Food_home"
                    self.tones{1}.play(1);
                case "Empty_home"
                    self.tones{10}.play(1);
                case "Food_away"
                    self.tones{1}.play(1);
                case "Empty_away"
                    self.tones{10}.play(1);
            end
        end

        % process zone
        function ProcessZone(self)

            % we only care about new entries
            if (self.curZone == self.pastZone)
                return;
            end

            switch (self.curZone)
                case 1 % home
                    if self.next_reward==1
                        % self.TriggerReward_Home; % commented this out to see if it fixes the issue bjs 10/22/25
                        self.TriggerReward;
                        self.totalLaps = self.totalLaps + 1;
                        self.Play_Tone("Food_home");
                        self.next_reward=2;
                        % self.lap = [self.lap; self.lap(end)+1];
                    elseif self.next_reward==0
                        self.totalLaps = self.totalLaps + 1;
                        self.Play_Tone("Empty_home");
                        self.WriteMsg(sprintf('--- NO Feeder %d', self.curZone));
                        self.next_reward=2;
                        % self.lap = [self.lap; self.lap(end)];
                    end
                case {2,3,4}
                    if self.next_reward==2
                        pR = self.walk(self.totalLaps, self.curZone-1);
                        if rand() < pR
                            self.TriggerReward;
                            self.Play_Tone("Food_away");
                            self.next_reward = 1;
                            % self.lap = [self.lap; self.lap(end)];
                        else
                            self.Play_Tone("Empty_away");
                            self.next_reward = 0;
                            self.WriteMsg(sprintf('--- NO Feeder %d', self.curZone));
                            % self.lap = [self.lap; self.lap(end)];
                        end

                    end
            end
        end

        % close task - superclass OK

    end
end