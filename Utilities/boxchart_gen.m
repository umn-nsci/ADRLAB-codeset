function boxchart_gen(XData, YData, varargin)

% generalized boxchart
% call as boxchart_gen(XData, YData, ...)
% 
% XData can be 
%      a categorical 
%      a cell array of things that can be categoricalized
%      a cell array of cell arrays that can be categoricalized
%      e.g. boxchart_gen{{'a','b','a','c'}, ...  OR boxchart_gen([catA,catB,catA,catB],...) 
%                OR boxchart_gen{{{'a','b','a','c'}, [catA,catB,catA,catB]}, ...)
% YData must match XData in size
%
% varargin parameters
%     chart_function = @boxchart % can also be @swarmchart
% extra varargin parameters will be passed on to boxchart

chart_function = @boxchart;
varargin = process_varargin(varargin);

% fix XData if it's not categorical
if iscell(XData)
    if ~iscell(XData{1}) % cell array of stuff to categoricalize
        XData = categoricalize(XData);
    else % cell array of cell arrays
        XData = cellfun(@categoricalize, XData, UniformOutput=false);  % categoricalize each element of XData
        XData_full = XData{1};
        for iD = 2:length(XData)
            XData_full = XData_full .* XData{iD};
        end
        XData = XData_full;
    end
end

% call the chart function
chart_function(XData, YData, varargin{:});

end