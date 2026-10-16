function [varargout] = Load_Intan_TT(varargin)

if nargin == 1
    fname = varargin{1};
    records_to_get = [];
    record_units = 0;
elseif nargin == 2
    if strcmp(varargin{1}, 'get')
        switch (varargin{2})
            case 'ExpectedExtension'
                varargout{1} = '.intan_TT'; return;
            case 'AverageWaveform_ylim'
                varargout{1} = [-1000 1000]; return                
            otherwise
                error('Unknown get condition.');
        end
    else
        error('2 argins requires "get" as the first argument.');
    end    
elseif nargin == 3
    fname = varargin{1};
    records_to_get = varargin{2};
    record_units = varargin{3};
end

load(fname, 'T', 'WV', '-mat');
nT = length(T);

switch(record_units)
    case 1 %       1 - records_to_get is a timestamp list
        keep = ismember(T, records_to_get);
    case 2 %       2 - records_to_get is a record number list
        keep = records_to_get;
    case 3 %       3 - records_to_get is range of timestamps (a vector with 2 elements: a start and an end timestamp)
        keep = T >= records_to_get(1) & T <= records_to_get(2);
    case 4 %       4 - records_to_get is a range of records (a vector with 2 elements: a start and an end record number)
        keep = records_to_get(1):records_to_get(2);
    case 5 %       5 - return only the count of spikes (records_to_get should be [])
        varargout{1} = length(T); 
        return;
    otherwise
        keep = true(size(T));
end

varargout{1} = T(keep);
varargout{2} = WV(keep,:,:);


%%

