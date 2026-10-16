classdef ADRLAB_Video_Timer < ADRLAB_Video

    properties
        t,x,y;
        myTimer;
    end

    methods
        % constructor
        function V = ADRLAB_Video_Timer()
            V@ADRLAB_Video();
            V.t = nan;
            V.x = nan;
            V.y = nan;
            V.myTimer = ...
                timer('StartFcn', {@ADRLAB_Video_Timer.TimerStart0, V}, ...
                'StopFcn', {@ADRLAB_Video_Timer.TimerStop0, V}, ...
                'TimerFcn', {@ADRLAB_Video_Timer.TimerStep0, V}, ...
                'period', 0.033, ...
                'ExecutionMode','fixedRate', ...
                'UserData', V);
        end

        function delete(V)
            stop(V.myTimer);
            delete(V.myTimer);
            delete@ADRLAB_Video(V);
        end

        function start(V)
            start(V.myTimer);
        end

        function stop(V)
            stop(V.myTimer);
        end
    end

    methods (Hidden, Static)
        function TimerStart0(~,~,V)
            if isempty(V.trackingFP)
                fprintf('Video tracking file not initialized.\n');
                stop(V.myTimer);
            else
                fprintf('Starting video timer.\n');
            end
        end

        function TimerStop0(~,~,~)
            fprintf('Stopping video timer.\n');
        end

        function TimerStep0(~,~,V)
            [V.t,V.x,V.y] = V.TrackRat();
            V.WriteToTrackingFile(V.x,V.y,V.t);
        end
    end

end