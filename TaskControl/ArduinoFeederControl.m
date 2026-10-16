classdef ArduinoFeederControl < handle
    % Arduino Feeders 
    % Requires IntanTimestamp_w_TTLs arduino to be loaded on the arduino
    % sends the '0' to '9' to TTL trigger a 5ms pulse (firing a feedr) to
    % pinOut 0 to 9.
    
    properties
        command = nan;
        busy = false;
        interPULSEinterval = 0.1; % prevent from sending faster than this
        interPELLETinterval = 0.25; % for multiple pellet firings
        
        port;
        sobj; % arduino device "serial object"

        feederTimer;  % timer object for firing feeders more than once
                
        sourceObject; % source object (so can get time in task from it)
        intanTimer; % is empty if not using intan
    end
    
    methods
        function self = ArduinoFeederControl(port, sourceObject, useIntan)
            if nargin<2, sourceObject = []; end
            if nargin<3, useIntan = false; end
            
            if useIntan
                assert(~isempty(sourceObject));
                self.sourceObject = sourceObject;
                self.intanTimer = timer('ExecutionMode', 'fixedRate', 'Period', 1.0, ...
                    'TimerFcn', {@ArduinoFeederControl.SendTimestamp, self});
            else
                self.intanTimer = [];
            end
                            
            self.command = nan;
            self.busy = false;
            
            self.feederTimer = timer('ExecutionMode','fixedSpacing', ...
                'Period', self.interPELLETinterval, ...
                'TimerFcn', {@ArduinoFeederControl.FireOnce, self});
            
            % Set the class sobj to the arduino
			self.sobj = [];
            self.port = [];
            if ~isempty(port)
                self.open(port);
            end
        end
                
        function delete(self)
            delete(self.sobj);            
            delete(self.feederTimer);
        end
        
        function open(self, port)
            try
                self.sobj = serial(port, 'BaudRate', 19200, 'DataBits', 8, 'Terminator','CR', 'InputBufferSize', 1024); %create serial port obj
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
                fclose(self.sobj);
                delete(self.sobj);
                self.sobj = [];
                self.port = [];
            end            
        end
        
        function SendChar(self, char)
            fwrite(self.sobj, char); % send character to command
        end
        
        function FireFeeder(self, site, nP)      
            assert(~isempty(self.sobj), 'No arduino to send command to.');
            
            if nargin==2
                nP = 1;
            end
            
            if ischar(site)
                self.command = site;
            else
                assert(site >= 0 && site <= 9);
                self.command = char('0'+site);
            end          
            
            set(self.feederTimer, 'TasksToExecute', nP);
            if (self.busy)
                disp('Arduino busy... Delaying Feed');
                set(self.feederTimer, 'StartDelay', self.interPULSEinterval);
            end 
            if get(self.feederTimer, 'TasksExecuted') < get(self.feederTimer,'TasksToExecute')
                % choking
                stop(self.feederTimer);
                start(self.feederTimer);            
            else
                start(self.feederTimer);
            end
        end                 
    end
    
    methods(Static)                
        function FireOnce(~, ~, M)
            fwrite(M.sobj, M.command, 'char');
        end
        
        function SendTimestamp(~,~,self)
            % Sends timestamp to Arduino
            % secs - matlab time (in s) since session start
            % sobj - serial object for the arduino
            self.busy = true;
            fwrite(self.sobj, 't'); %let arduino know ASAP
            ms = uint32(1000 * self.sourceObject.t);
            fwrite(self.sobj, uint8(bitand(255, ms)));
            fwrite(self.sobj, uint8(bitand(255, bitshift(ms, -8))));
            fwrite(self.sobj, uint8(bitand(255, bitshift(ms, -16))));
            fwrite(self.sobj, uint8(bitand(255, bitshift(ms, -24))));
            %pause(0.002);
            self.busy = false;
        end     
        
        function ClearSerialObjects()
            A = instrfind;
            if ~isempty(A)
                disp(A)
                yn = input('Delete these? [Y/N]', 's');
                if strcmpi(yn, 'Y')
                    delete(A);
                    disp('Deleting instruments.');
                else
                    disp('Operation not done.');
                end
            end
        end            
            
    end    
end

