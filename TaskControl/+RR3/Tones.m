classdef Tones < handle
    properties (Constant)
        fs = 14000; %sampling frequence Hz
    end
    properties
        FeederTone = 1000; %Hz
        FeederToneIncrease = 175;
        FeederToneDecrease = 175;
        ToneDuration = .1; %seconds

        tones;
        nTones;
    end

    methods
        function self = Tones(nTones, varargin)
            self.nTones = nTones;

            while ~isempty(varargin)
                self.(varargin{1}) = varargin{2};
                varargin = varargin(3:end);
            end

            self.Build_Tones;
        end

        function Build_Tones(self)
            % freq = logspace(log10(self.FeederTone), log10(self.max_freq), self.ultimate_delay); %RROW
            freq = self.FeederTone:self.FeederToneIncrease:self.FeederTone +  (self.FeederToneIncrease * (self.nTones-1));
            t = 0:1/self.fs:self.ToneDuration;
            x = sin(2*pi*freq'*t);
            for iD = 1:self.nTones
                self.tones{iD} = audioplayer(x(iD,:),self.fs, 24);
            end
        end
        function PlayTone(self,key)
            assert(key > 0 && key <= self.nTones)
            self.tones{key}.play;
        end
    end
end
