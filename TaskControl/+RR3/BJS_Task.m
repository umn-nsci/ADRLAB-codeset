classdef BJS_Task < ADRLAB_Task

    properties (Constant)
        INTAN_SIGNAL = 2;
    end

    methods (Static)
        function Start_Tone
            Fs = 14000;              % Sampling Frequency
            t = linspace(0,.5,Fs);   % One Second Time Vector
            w = 2*pi*1000;           % Radian Value To Create 1kHz Tone
            s = sin(w*t);            % Create Tone
            sound(s,Fs);
        end
    end

end