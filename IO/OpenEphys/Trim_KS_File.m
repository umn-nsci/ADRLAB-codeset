function Trim_KS_File(fn_in, fn_out, nCh, start, stop, options)

% TrimKilosortFile(fn_in, fn_out, nCh, start, stop, options)
% 
% fn_in : KS file input
% fn_out : KS file output 
% nCh : number of channels in the file
% start, stop : start and stop times (in seconds)
%
% options.fs = 30000

arguments
    fn_in (1,1) string;
    fn_out (1,1) string;
    nCh (1,1) {mustBeInteger, mustBePositive};
    start (1,1) double;
    stop (1,1) double;   

    options.fs = 30000;
end

% start stop sample
start_sample = floor(start * options.fs);
stop_sample = ceil(stop * options.fs);

% open files

assert(exist(fn_in, "file"));
fp_in = fopen(fn_in, "rb");
fp_out = fopen(fn_out, "wb");
assert(fp_in ~= -1);
assert(fp_out ~= -1);

% go and write
fseek(fp_in, start_sample * 2 * nCh, "bof");
D = fread(fp_in, (stop_sample - start_sample) * nCh, "*int16", "ieee-le");
fwrite(fp_out, D, "int16", "ieee-le");

% close
fclose(fp_in);
fclose(fp_out);
