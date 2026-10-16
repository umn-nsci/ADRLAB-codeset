classdef NovelObjectLocationHabituation < ADRLAB_Task
    
    properties        
        sessionTimes = [10] * 60;  % times for initial sample; delay; test
        sessionIn = 0;
       
        EOTaskSound;
    end
    
    methods
        % constructor
        function self = NovelObjectLocationHabituation(subject, arduinoPort, useIntan)
            self@ADRLAB_Task(subject, arduinoPort, useIntan);
            
            self.taskName = 'Novel Object Location Habituation';
            self.homeDirectory = 'E:/';
            
            self.zoneNames = {'Habituation'};
            
            % *** Need to set up to align to recording times
            
            self.EOTaskSound = load('chirp.mat');
            self.EOTaskSound.y = self.EOTaskSound.y(1:1000);
        end
        
        function iZ = inZone(self, ~, ~)
            iZ = self.sessionIn;
        end
         
        % use standard close task
    end
end