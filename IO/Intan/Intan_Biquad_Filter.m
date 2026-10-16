function data_out = Intan_Biquad_Filter(data_in,  options)

arguments
    data_in
    
    options.filter_type = 'spike';
    options.fs = 30000;
    options.fc = 250;
end

switch (options.filter_type)
    case {'highpass1', 'spike'}
        k = exp(-2*pi*options.fc/options.fs);
        b = [1 -1 0]; 
        a = [1 -k 0];
    case {'highpass2'}
        k = tan(pi * options.fc / options.fs);
        q = 0.5;
        b0 = 1.0 / (1.0 + k / q + k * k);
        b1 = (-2.0 * b0);
        b2 = b0;
        a1 = (2.0 * (k * k - 1.0) * b0);
        a2 = ((1.0 - k / q + k * k) * b0);
        b = [b0 b1 b2]; a = [1 a1 a2];
    otherwise
        error('filter type %s not yet implemented.', filter_type);
end

data_out = filter(b,a,data_in);
