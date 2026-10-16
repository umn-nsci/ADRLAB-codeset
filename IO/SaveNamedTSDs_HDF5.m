function SaveNamedTSDs_HDF5( tsds, tsdnames, savepath, metadata)
    % Save a cell array of tsds with names described by a same-length cell array tsdnames
    % into a MAT 7.3 (HDF5) format file.
    %
    % metadata is an optional argument of any type (preferably string or struct)
    %   describing the saved tsds. If fields of the struct are a cell array
    %   of length(tsds) then the items are assumed to be paired with each
    %   tsd and stored within their metadata field rather than the global
    %   metadata field.

    if ~exist('metadata', 'var')
        metadata = 'Empty';
    end

    % Push input into cell arrays for singletons
    if ~iscell(tsds)
        tsds = {tsds};
    end
    if ~iscell(tsdnames)
        tsdnames = {tsdnames};
    end
    
    % Determine which metadata fields pair with tsds
    metadata_multifields = {};
    if isstruct(metadata)
        metadata_fields = fieldnames(metadata);
        for i=1:numel(metadata_fields)
            field = metadata_fields{i};
            item = metadata.(field);
            if iscell(item) && length(item) == length(tsds)
                metadata_multifields = {metadata_multifields; field};
            end
        end
    end
    
    % Build a named tsd structure
    for i=1:numel(tsds)
        tsd = tsds{i};
        tsdname = char(tsdnames{i});
        ntsd.(tsdname).time = tsd.T;
        ntsd.(tsdname).data = tsd.D;
        
        % Assign the relevant metadata
        if length(metadata_multifields) > 1
            for j=2:length(metadata_multifields)
                field = metadata_multifields{j};
                item  = metadata.(field);
                ntsd.(tsdname).metadata.(field) = item{i};
                metadata.(field){i} = ['Stored in ' tsdname];
            end
        end
    end

    % Remaining metadata is global
    ntsd.metadata = metadata;
    
    save(savepath, '-struct', 'ntsd', '-v7.3');
end

