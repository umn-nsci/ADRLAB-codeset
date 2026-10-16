function SaveTSD_HDF5(tsa, savepath, metadata)
    % Save an unpacked TSD object to a MAT 7.3 (HDF5) file.
    %
    % metadata is an optional argument of any type (preferably string or struct)
    %   describing the saved tsd

    if ~exist('metadata', 'var') || isempty(metadata)
        metadata = 'Empty';
    end

    metatsd.time = tsa.T;
    metatsd.data = tsa.D;
    metatsd.metadata = metadata;
    
    save(savepath, '-struct', 'metatsd', '-v7.3');
end

