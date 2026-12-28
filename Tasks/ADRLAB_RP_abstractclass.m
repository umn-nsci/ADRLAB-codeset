classdef(Abstract) ADRLAB_RP_abstractclass < ADRLABW_BaseData

    methods
        
        % ====================
        % substructure methods
        function Build_R(R) %#ok<MANU>
        end

        function Process_One_Session(R, iS, sd, hW) %#ok<INUSD>
        end
       
        function Post_Processing(R) %#ok<MANU>
        end
        
        % ====================
        % constructor
        function R = ADRLAB_RP_abstractclass(fc, varargin)
            R@ADRLABW_BaseData(fc, varargin{:});
            R.Build_R();
        end
        
        % ====================
        % Go
        function Go(R, starting_iS)
            arguments
                R
                starting_iS = 1;
            end
            hW = waitbar(0); 
            t = nan(R.nS,1);
            for iS = starting_iS:R.nS
                tic;
                sd = TaskInit(R.fc{iS});

                figure(hW);
                waitbar(iS/R.nS, hW, sprintf('%d: %s (%.0f s to go)', iS, sd.ExpKeys.SSN, (1+R.nS-iS)*nanmean(t)));                
                
                R.UpdateOneSession(iS,sd);
                R.Process_One_Session(iS, sd, hW);

                t(iS) = toc;
            end
            delete(hW);
            
            R.Post_Processing();
        end
    end       
end