classdef TuningCurves_C

    % transforms TuningCurves structure into a class for subclassing
    % see TuningCurves for details of algorithm   

    properties
        H
        Occ
        Hn

        min
        max
        nBin        
    end       

    methods
        function TC = TuningCurves_C(varargin)
            TC0 = TuningCurves(varargin{:});

            for fld = ["H", "Occ", "min", "max", "nBin", "Hn"]
                TC.(fld) = TC0.(fld);
            end
        end

        function n = nC(TC)
            n = size(TC.H,1);
        end

        function n = nD(TC)
            n = size(TC.nBin,2);
        end

        function R = limits(TC, d)
            assert(isscalar(d) && isfinite(d) && d > 0 && d <= size(TC.nBin,2));
            R = [TC.min(d) TC.max(d)];
        end

        function R.bins(TC,d)
            assert(isscalar(d) && isfinite(d) && d > 0 && d <= size(TC.nBin,2));
            R = linspace(TC.min(d), TC.max(d), TC.nBin(d));
        end
    end
end
