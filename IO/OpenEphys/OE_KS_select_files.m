function OE_KS_select_files(D, fn_out, channels2use)

% OE_KS_select_files(fn_out, fn_in, channels2use, J
% writes a KS file out selecting only those channels to use

switch class(D)
    case 'struct'
        D0 = D.data.data;
        D0 = reshape(D0, D.nCh, []);
        D0 = D0(channels2use,:);
    case 'tsd'
        D0 = D.data';        
        D0 = D0(channels2use, :);
    otherwise
        error("Unknown type for data");
end

fid = fopen(fn_out, "wb");
fwrite(fid, D0, "int16", "ieee-le");
fclose(fid);
