function Display_LFP_probe_channels(sd, J, varargin)

% Display_LFP(sd, J, parms)
%
% Displays LFP plots at geometry specified in probe channel map J.
%
% J can be read in as Read_JSON_Channel_Map(FindFile('*channel-map.json'));
% parms:
%   display = {'raw', 'masimore','psd'}
%   t0 = sd.ExpKeys.TimeOnTrack;
%   t1 = sd.ExpKeys.TimeOffTrack;
%   fs = 2000
%   window = 1024;

display = 'masimore';
t0 = sd.ExpKeys.TimeOnTrack;
t1 = sd.ExpKeys.TimeOffTrack;
fs = 2000;
window = 1024;  % 1/2 s
process_varargin(varargin);

nLFP = length(J.fnames_proc);

min_x = min(J.geometry(:,1));
min_y = min(J.geometry(:,2));
max_x = max(J.geometry(:,1));
max_y = max(J.geometry(:,2));
scale_x = 4/nLFP;
scale_y = 4/nLFP;

T = LoadIntanLfpTime(FindFile('*-LfpTime.dat'));
fs = 1./median(diff(T));

fH = figure; clf;
for iLFP = 1:nLFP
    D = LoadIntanLfp(J.fnames_proc{iLFP});
    ix0 = binsearch(T, t0);
    ix1 = binsearch(T, t1);
    D = D(ix0:ix1);

    x0 = 0.05 + 0.9* (J.geometry(iLFP,1) - min_x)/(max_x - min_x);
    y0 = 0.05 + 0.9* (J.geometry(iLFP,2) - min_y)/(max_y - min_y);
    a = axes('Parent', fH, 'Position', [x0 y0 scale_x scale_y]);

    switch (display)
        case 'masimore'
            [~,f,~,p] = spectrogram(D, window, 0, 1:300, fs);
            C = corrcoef(p');
            imagesc(a, f,f,C);
            clim([0 0.5]);
            axis off

        case 'psd'
            [~,f,~,p] = spectrogram(D, window, 0, 1:300, fs);           
            semilogy(a, f, nanmean(p')); %#ok<NANMEAN>

        case {'theta', 'delta'}
            [~,f,~,p] = spectrogram(D, window, 0, 1:300, fs);           
            semilogy(a, f, nanmean(p')); %#ok<NANMEAN>
            xlim([0 50]);
            
        case 'raw'
            plot(T,D);
            axis off

        case 'fname'
            [~,fn] = fileparts(J.fnames_proc{iLFP});
            text(0,0.5,fn);

        otherwise
            error('Unknown display parameter - use "masimore" "psd" or "raw".');
    end
    drawnow;
end

end