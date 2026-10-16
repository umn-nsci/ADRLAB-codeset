classdef DelayDiscountingTraining < RR3.DelayDiscounting

    properties (Constant)
        FeederTone = 1000; %Hz
        FeederToneIncrease = 175;
        FeederToneDecrease = 175;
        ToneDuration = .1; %seconds
        fs = 192000; %sampling frequence Hz
    end
    properties
        next_reward %1 = at home, %2 elsewhere
        startTone
        tones;
        nTones;
        max_delay
    end

    methods
        %constructor
        function self = DelayDiscountingTraining(subject,DD,options)
            arguments
                subject
                DD

                options.useIntan = true;
                options.maxTime = 1800;
                options.homeDirectory = 'E:\'
                options.nP = DD(2,:);
                options.max_delay = 30;
            end

            self@RR3.DelayDiscounting(subject, useIntan=options.useIntan,...
                maxTime=options.maxTime, homeDirectory=options.homeDirectory);
            fprintf('Building DD Paradigm');

            self.taskName = 'Delay Discounting';
            self.DD = DD;
        end
        function InitializeTask(self)
            self.Build_Tones;
            InitializeTask@RR3.DelayDiscounting(self); %initialize superclass
            self.Start_Tone;
        end

        function Start_Tone(self)
            Fs = 14000;              % Sampling Frequency
            t = linspace(0,.5,Fs);   % One Second Time Vector
            w = 2*pi*1000;           % Radian Value To Create 1kHz Tone
            s = sin(w*t);            % Create Tone
            sound(s,Fs);
        end
        function Build_Tones(self)
            % freq = logspace(log10(self.FeederTone), log10(self.max_freq), self.ultimate_delay); %RROW
            freq = self.FeederTone:self.FeederToneIncrease:self.FeederTone +  (self.FeederToneIncrease * (self.nTones-1));
            t = 0:1/self.fs:self.ToneDuration;
            x = sin(2*pi*freq'*t);
            for iD = 1:self.max_delay
                self.tones{iD} = audioplayer(x(iD,:),self.fs, 24);
            end
        end
        function Play_Tones(self,key)
            switch(key)
                case "Food_home"
                    self.tones{1}.play(1);
                    % case "Larger_later"
                    % case "Smaller_sooner"
            end
        end
        %%%%%%%%%%%%%%%%%%%
        %% %6   %5   %9  %%
        %%               %%
        %% %2        %3  %%
        %%               %%
        %% %7   %4   %10 %%
        %%               %%
        %% %8   %1   %11 %%
        %%%%%%%%%%%%%%%%%%%
        %process zone
        function ProcessZone(self)
            %we only care about new entries
            if (self.curZone == self.pastZone)
                return;
            end
            switch (self.curZone)
                case 0
                    self.curZone = self.pastZone; % this will happen once.
                case 1 %home
                    if isnan(self.pastZone) || ismember(self.pastZone,2:11)
                        self.totalLaps = self.totalLaps + 1;
                    end
                case 2 % left feeder
                    if self.pastZone == 6
                        self.delay2reward = self.DD(1,1);
                        if  self.delay2reward < 0
                            self.delay2reward =  self.delay2reward;
                        elseif  self.delay2reward == 0 %animal waited out reward
                            self.TriggerReward;
                            self.totalPellets = self.totalPellets + self.DD(2,1);
                            self.delay2reward = -1;  % -1 means already got reward

                            % which was the last feeder, do we increase or keep the same
                            if self.DD(1,1) > 1 % if this is the larger reward
                                while self.DD(1,1) >1 %as long as it is larger than one second
                                    if self.feederFired(end) == self.feederFired(end-1) % this is the same feeder as last time
                                        self.DD(1,1) =  self.DD(1,1) +1; %add a second
                                    elseif self.feederFired(end) ~= self.feederFired(end-1) % this is the opp feeder
                                        self.DD(1,1) =  self.DD(1,1) -1; % minus a second
                                    end
                                end
                            end
                        elseif toc(self.tone_timer) > 1
                            self.WriteMsg(sprintf('Delay: %d s to reward', self.delay2reward));
                            self.tone_timer = tic;
                            self.tones{self.delay2reward}.play(1);
                            self.delay2reward = self.delay2reward - 1;
                        end
                    end
                case 3 %right feeder
                    if self.pastZone ==9
                        self.delay2reward = self.DD(1,2);
                        if  self.delay2reward < 0
                            self.delay2reward =  self.delay2reward;
                        elseif  self.delay2reward == 0 %animal waited out reward
                            self.TriggerReward;
                            self.totalPellets = self.totalPellets + self.DD(2,2);
                            self.delay2reward = -1;  % -1 means already got reward
                            % which was the last feeder, do we increase or keep the same

                            if self.DD(1,1) > 1 % if this is the larger reward
                                while self.DD(1,1) >1 %as long as it is larger than one second
                                    if self.feederFired(end) == self.feederFired(end-1) % this is the same feeder as last time
                                        self.DD(1,2) =  self.DD(1,2) +1; %add a second
                                    elseif self.feederFired(end) ~= self.feederFired(end-1) % this is the opp feeder
                                        self.DD(1,2) =  self.DD(1,2) -1; % minus a second
                                    end
                                end
                            end
                        elseif toc(self.tone_timer) > 1
                            self.WriteMsg(sprintf('Delay: %d s to reward', self.delay2reward));
                            self.tone_timer = tic;
                            self.tones{self.delay2reward}.play(1);
                            self.delay2reward = self.delay2reward - 1;
                        end
                    end
                case 4 % stem
                case 5 % choice point
                case 6 % top left corner
                case 7 % left exit feeder
                    %activate this affer feeder fired?
                case 8 % bottom left corner
                case 9 % top right corner
                case 10 % right exit feeder
                    %activate this after feeder fired?
                case 11 % bottom right feeder

            end
        end

        function DD = saveobj(self) %DD row 1 is delays, row 2 is nP
            if self.DD(1,1) > 1
                self.DD(1,1) = self.delay2reward;
            elseif self.DD(1,2) > 1
                self.DD(1,2) = self.delay2reward;
            end
            DD.finalDelay = self.DD;
        end
    end
end