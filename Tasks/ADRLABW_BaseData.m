classdef ADRLABW_BaseData < handle

    % baseline data class for ADRLAB wrappers
    % 
    % 
    % ADR 2023 Sept 03: added fc to baseclass
    
    properties        
        fc
        nS
        
        SSN
        Rat
        Sex        
    end
    
    methods
        
        % constructor
        function R = ADRLABW_BaseData(inp, varargin)
            if iscell(inp)
                R.fc = inp;
                R.nS = length(R.fc);
            else
                assert(isfinite(inp));
                assert(inp - floor(inp)==0)
                R.nS = inp;
                R.fc = cell(R.nS,1);               
            end
            R.SSN = cell(R.nS,1);
            R.Rat = cell(R.nS,1);
            R.Sex = cell(R.nS,1);

            while ~isempty(varargin)
                assert(length(varargin) > 1, "parameters must be passed in in pairs.");
                assert(isprop(R, varargin{1}), "%s is not a property of class %s.", varargin{1}, class(R));
                R.(varargin{1}) = varargin{2};
                varargin = varargin(3:end);
            end
        end
                
        function UpdateOneSession(R, iS, sd)
            R.fc{iS} = sd.ExpKeys.fd;
            R.SSN{iS} = sd.ExpKeys.SSN;
            R.Rat{iS} = ParseSSN(sd.ExpKeys.SSN);
            if isfield(sd.ExpKeys, 'Sex')
                R.Sex{iS} = sd.ExpKeys.Sex;
            elseif isfield(sd.ExpKeys, 'sex')
                R.Sex{iS} = sd.ExpKeys.sex;
            end
        end
          
        function CurateData(R)
            assert(~any(cellfun(@isempty, R.SSN)));
            assert(~any(cellfun(@isempty, R.Rat)));
        end
        
        function bool = eq(R1, R2)
            bool = true;           
            bool = bool && R1.nS == R2.nS;
            bool = bool && all(strcmp(R1.SSN, R2.SSN));
            if iscategorical(R1.Rat) 
                bool = bool && all(R1.Rat == R2.Rat);
            else
                bool = bool && all(strcmp(R1.Rat, R2.Rat));
            end
            if iscategorical(R2.Rat)
                bool = bool && all(R1.Sex == R2.Sex);
            else
                bool = bool && all(strcmp(R1.Sex, R2.Sex));
            end
        end
        
        function T = RPtoTable(RP)              
            fn = fieldnames(RP);
            for iF = 1:length(fn)
                if length(RP.(fn{iF}))==RP.nS && size(RP.(fn{iF}),2)==1
                    R0.(fn{iF}) = RP.(fn{iF});
                end
            end
            T = struct2table(R0);
        end
    end
end