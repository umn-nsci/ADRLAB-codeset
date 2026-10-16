classdef LinearTrack_SolarArc < RR2.LinearTrack

    properties (Constant)
        solar_arc_Arduino_Port = 'COM4';       
    end

    properties
        solar_arc_n_steps = 110-30;

        solar_arc_ArduinoObject;
        solar_arc_last_step_time;
        solar_arc_this_step_time;
        solar_arc_step_time;
    end

    methods

        % constructor
        function self = LinearTrack_SolarArc(subject, options)
            arguments
                subject

                options.useIntan = true;
                options.maxTime = 1800;
                options.homeDirectory = 'E:\';
                options.nP = 2;
            end

            self@RR2.LinearTrack(subject, ...
                useIntan=options.useIntan, maxTime=options.maxTime, ...
                homeDirectory=options.homeDirectory, nP=options.nP);
            fprintf('Building RR2.LinearTrack with Solar Arc. ');
            
            self.taskName = 'LinearTrackSolarArc';            
        end

        % initialize task
        function InitializeTask(self)
            self.InitializeTask@RR2.LinearTrack; % initialize superclass [includes video]
            self.Initialize_Solar_Arc_Arduino;
        end

        function Initialize_Solar_Arc_Arduino(self)
            W = warning; warning('off');
            fprintf('Initializing solar arc arduino: %s.\n', self.solar_arc_Arduino_Port);
            self.solar_arc_ArduinoObject = ArduinoFeederControl(...
                self.solar_arc_Arduino_Port, self, false);
            self.solar_arc_last_step_time = nan;  
            self.solar_arc_step_time = self.maxTime/self.solar_arc_n_steps;
            warning(W);
            pause(0.5);
            self.solar_arc_ArduinoObject.SendChar('c');
        end

        function Check_and_Step_Solar_arc(self)
            if ~get(self.ui_PauseButton, 'Value') ... % we're not paused
             && (etime(clock, self.solar_arc_last_step_time) > self.solar_arc_this_step_time)
                self.solar_arc_ArduinoObject.SendChar('s');
                self.solar_arc_last_step_time = clock;
                self.solar_arc_this_step_time = self.solar_arc_step_time;
                self.WriteMsg('STEP solar arc');
                self.arduinoObject.SendChar('3');
            end
        end

        function UnpauseMe(self)
            pausedTime = self.UnpauseMe@ADRLAB_Task();
            self.solar_arc_this_step_time = self.solar_arc_this_step_time + pausedTime;
        end

        % process zone
        function ProcessZone(self)
            self.Check_and_Step_Solar_arc;
            self.ProcessZone@RR2.LinearTrack;
        end

        % run task
        function RunTask(self)
            self.solar_arc_ArduinoObject.SendChar('r');
            self.solar_arc_last_step_time = clock;
            self.solar_arc_this_step_time = self.solar_arc_step_time;
            
            self.RunTask@RR2.LinearTrack();
        end

        % close task 
        function CloseTask(self)
            self.solar_arc_ArduinoObject.SendChar('c');
            pause(.3);
            self.solar_arc_ArduinoObject.close();
            self.CloseTask@RR2.LinearTrack();
        end

    end
end