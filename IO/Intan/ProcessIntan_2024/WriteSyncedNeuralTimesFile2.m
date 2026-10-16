function WriteSyncedNeuralTimesFile2(time_alignment_fn, options)

% WriteSyncedNeuralTimesFile2(time_alignment_fn, options)
% 
%  Replaces WriteSyncedNeuralTimesFile, but uses a different set of inputs.
%  Generates the same time_aligned.dat output for use in Intan_to_kilosort
%
% Inputs: time_alignment_fn - a .mat file containing matched
% "behavioral_times" and "intan_times".  
%
% options
%   time_fn : intan time file to read (default 'time.dat')
%   fs : fs to use (if nan then loads from rhd_fn, default nan)
%   rhd_fn : rhd2000.mat file name (default 'rhd2000.mat')
%   fn_out : file to write out (defaults to 'time_aligned.dat')
%   method : linear or polyfit, defaults to polyfit 
%                  polyfit is y = mx+b [lslinear]
%                  linear is linear interpolation
%
% ADR 2025-07-14

arguments 
    time_alignment_fn (1,:) char;

    options.time_fn (1,:) = 'time.dat';
    options.fs (1,:) double = nan;
    options.rhd_fn (1,:) char = 'rhd2000.mat';
    options.fn_out (1,:) char = 'time_aligned.dat';
    options.method (1,:) char {mustBeMember(options.method, {'linear','polyfit'})} = 'polyfit'; 
end

if isnan(options.fs)
    rhd = load(options.rhd_fn);
    fs = rhd.frequency_parameters.amplifier_sample_rate;
else
    fs = options.fs;
end

T = LoadIntanTime(options.time_fn, fs);    

TA = load(time_alignment_fn);
assert(length(TA.behavior_times)==length(TA.intan_times));

switch (options.method)
    case 'polyfit'
        % lsline interpolation of best fit of all points
        % assumes intan is reliably constant
        
        p = polyfit(TA.intan_times, TA.behavior_times, 1);
        T0 = polyval(p, T);

    case 'linear'
        % linear interpolation
        % needs to extrapolate
        
        T0 = interp1(TA.intan_times, TA.behavior_times, T, 'linear');
end

%Write the aligned times to file
fp = fopen(options.fn_out, 'wb');
fwrite(fp, T0, 'double'); 
fclose(fp);

end