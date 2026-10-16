function fn_out = OE_WriteNeuralTimesFile(fn_in, fn_out, D)

arguments
    fn_in
    fn_out
    D
end

if exist(fn_in, "file")
    fprintf('Syncronizing times with time_alignment_file: %s\n', fn_in);
    TA = load(fn_in);
    assert(length(TA.behavior_times)==length(TA.intan_times));
    T0 = interp1(TA.intan_times, TA.behavior_times, D.TS, 'linear');
else
    fprintf('No time_alignnment_file, using raw OE times.\n');
    T0 = D.TS;
end
fp = fopen(fn_out, 'wb');
fwrite(fp, T0, 'double'); 
fclose(fp);