classdef Clusterless_Features < handle
    
    properties
        T
        feature
        D_site2site
        comparison_function
    end
    
    methods
        function F = Clusterless_Features()
            F.T = [];
            F.feature = [];
            F.D_site2site = [];
            F.comparison_function = @(varargin) error('Undefined abstract class');
        end
    end
    
end
