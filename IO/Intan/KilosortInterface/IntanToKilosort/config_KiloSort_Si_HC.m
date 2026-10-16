%Buzsaki HC setting
TemplateMultiplier = 8;

[~, ~, ~, ~, fs, connected, ~ ,~, ~] = GetChannelMap(chanMap_fname);
ops.parfor = 0;
ops.fs = fs; %need to set this automatically later
ops.NchanTOT = length(connected);
ops.Nchan = sum(connected > 1e-6);

windowTime = 1.6;
ops.Nfilt = ops.Nchan*TemplateMultiplier - mod(ops.Nchan*TemplateMultiplier, 32); %the higher this is the likier that things will get split, but it can be possibly managed by post processing. 
%It also ensures that things are cut properly that there are enough templates created for all the different spike waveforms. 
%According to github low FR neurons always create a problem with template
%cration and this shouldn't necessarily solve that but may make it better
%mod is because it has to be a multiplier of 32
ops.nt0 = round(windowTime*ops.fs/1000); %48 samples, Buzsaki was 32 samples with same window though 1.6ms

ops.nNeighPC = min([16, ops.Nchan]); %visualization only
ops.nNeigh = min([16, ops.Nchan]); %visualization only

ops.whiteningRange = min([64 ops.Nchan]); %how many channels to whiten together
ops.criterionNoiseChannels = 0.00001; 

ops.nfullpasses = 6;
ops.maxFR = 40e3; %maximum number of spikes to extract, probably want it to be high for DLS as well
ops.fshigh = 500;
ops.fslow = 8000;
ops.ntbuff = 64;
ops.NT = 32*1028 + ops.ntbuff; %batch size

ops.Th = [6 10 10]; %zscore of detecting spikes on template-filtered data
ops.lam =  [12 40 40]; %1/scaling factor for valuing residuals. 
%Higher lambda causes the algorithm to try and be closer to the template
%essentiallycd ..

ops.spkTh = -4; 
ops.maskMaxChannels = 8;
ops.nFiltMax = 80000;
