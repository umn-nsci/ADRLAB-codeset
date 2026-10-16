classdef RobotControl < handle
    % Control designed for OSOYOO robot for "robogator" task 
    % Requires Osoyoo-car-control to be loaded on to the robot
           
    % ADR / CCD 2022-09-15 changed bluetooth to wired for speed

    
    properties
        command = nan;
        
        port;
        sobj = [];

        legoev3 = []; % lego ev3 if empty then not present
        jaws = [];
        jawsOpen;
        jawsTimer; % timer object for running jaws
        screechTones = 1000 * repmat(1:15,1,3);
        screechCounter = 1;
        screechTimer; 
        
        cmdStack = [];
        cmdTimer;  % timer object for next current motion  
        
        busy = false;

    end
    
    methods
        function self = RobotControl(port)
            self.cmdTimer = timer('TimerFcn', {@RobotControl.executeCommand, self}, ...
                'StartFcn', {@RobotControl.busyTrue, self}, ...
                'StopFcn', {@RobotControl.busyFalse, self}, ...
                'ExecutionMode', 'fixedSpacing', 'busyMode', 'queue', 'StartDelay', 0);
            
           self.jawsTimer = timer('TimerFcn', {@RobotControl.executeJaws, self}, ...
               'StopFcn', {@RobotControl.closeJaws, self}, 'StartDelay', 0, ...
               'ExecutionMode', 'fixedSpacing', 'TasksToExecute', 6, 'busyMode', 'queue','Period', 0.25);           
           
           self.screechTimer = timer('TimerFcn', {@RobotControl.executeScreech, self}, ...
               'StartFcn', {@RobotControl.startScreech, self}, ...
               'ExecutionMode', 'FixedRate', 'Period', 0.001, 'TasksToExecute', length(self.screechTones));
           
           % attach the ev3
           self.legoev3 = legoev3('usb');
           self.jaws = motor(self.legoev3, 'D');
           self.jawsOpen = false;
           self.jaws.Speed = -100;                      
           
           % set the class sobj to the arduino
           self.sobj = [];
           self.port = [];
           if ~isempty(port)
               self.open(port);
           end
        end
                
        function delete(self)
            self.close();
            delete(self.cmdTimer);
        end
        
        function open(self, port)
            try
                self.sobj = serial(port, 'BaudRate', 9600, 'DataBits', 8, 'Terminator','CR', 'InputBufferSize', 1024); %create serial port obj
                self.port = port;
            catch SerialError
                disp('Unable to open serial port');
                self.sobj = [];
                return
            end
            pause(4);
            self.port = port;
            fopen(self.sobj);
        end
        
        function close(self)
            if ~isempty(self.sobj)
                self.stopRobot();
                fclose(self.sobj);
                delete(self.sobj);
                self.sobj = [];
                self.port = [];
            end            
        end
        
        function runRobot(self, cmd, t) % adds a stop to end of cmd stack
            start(self.screechTimer);
            start(self.jawsTimer);
            if (~self.busy)
                assert(~isempty(self.sobj));
                self.cmdStack = [cmd, 'X'];
                self.cmdTimer.TasksToExecute = length(self.cmdStack);
                self.cmdTimer.Period = t;
                start(self.cmdTimer);
            else
                disp('Slow down!  I''m workin'' here!');
            end
        end
        
        function stopRobot(self)
            assert(~isempty(self.sobj));
            fwrite(self.sobj, 'X');
        end

        function runForward(self, t); self.runRobot('M',t); end      
        function runBackward(self, t); self.runRobot('B', t); end
                        
    end
            
    methods(Static)                
        function executeCommand(~, ~, self)
            assert(~isempty(self.sobj)); 
            assert(~isempty(self.cmdStack));
            fwrite(self.sobj, self.cmdStack(1));
            self.cmdStack(1) = []; 
        end
        
        function executeJaws(~, ~, self)
            assert(~isempty(self.jaws));
            if self.jawsOpen
                stop(self.jaws);
                self.jawsOpen = false;
            else
                start(self.jaws);
                self.jawsOpen = true;
            end
        end
        
        function closeJaws(~, ~, self)
            assert(~isempty(self.jaws));
            stop(self.jaws);
        end
        
        function startScreech(~,~,self)
            self.screechCounter = 1;
        end
        
        function executeScreech(~,~,self)
            assert(~isempty(self.legoev3));
            self.legoev3.playTone(self.screechTones(self.screechCounter), 0.1, 100);
            self.screechCounter = self.screechCounter + 1;
        end
        
        function busyTrue(~,~,self)
            self.busy = true;
        end
        function busyFalse(~,~,self)
            self.busy = false;
        end
    end    
end

