function RHD = ADRLAB_read_Intan_RHD2000_directory(fd)

warning('This takes a HUGE amount of memory and will likely crash your computer.\n Proceed at your own risk.');

if nargin == 0
    fd = pwd;
end
fc = FindFiles('*.rhd', 'StartingDirectory', fd, 'CheckSubdirs', false);

ampT = [];
ampD = [];
adcT = [];
adcD = [];

nF = length(fc);
for iF = 1:nF
    [~,fn] = fileparts(fc{iF});
    tic; fprintf('%d/%d: %s ... ', iF, nF, fn);
    RHD0 = ADRLAB_read_Intan_RHD2000_file(fc{iF}, 'verbose', false);
    
    if isempty(ampT)
        ampT = RHD0.t_amplifier;
        ampD = RHD0.amplifier_data';
    else
        ampT = cat(1, ampT, RHD0.t_amplifier);
        ampD = cat(1, ampD, RHD0.amplifier_data');
    end
    if isempty(adcT)
        adcT = RHD0.t_board_adc;
        adcD = RHD0.board_adc_data;
    else
        adcT = cat(1, adcT, RHD0.t_board_adc);
        adcD = cat(1, adcD, RHD0.board_adc_data);
    end
    
    fprintf('(%.2f sec of data) ... %.2f sec\n', RHD0.t_amplifier(end), toc);
end

RHD.amp = tsd(ampT, ampD);
RHD.adc = tsd(adcT, adcD);