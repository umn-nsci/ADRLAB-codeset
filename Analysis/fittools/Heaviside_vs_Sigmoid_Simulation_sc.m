%%

% simulated data
threshLevels = 1:0.5:30;
noiseLevels = [0.1 0.5 2 5 10];
% tested delays
x = (1:30)';

% number of times to simulate a condition, nBoot
nBoot=1000;
nThresh = length(threshLevels);
nNoise = length(noiseLevels);

th = nan(nBoot,nThresh,nNoise);
ts = nan(nBoot,nThresh,nNoise);
tsh = nan(nBoot,nThresh,nNoise);
threshes = nan(nBoot,nThresh,nNoise);
prog = reshape(1:numel(th),[nBoot nThresh nNoise]);

t0 = clock;
fprintf('\n')
for iNoise=1:nNoise;
    for iThresh=1:nThresh;
        for iBoot=1:nBoot;
            thresholdTrue = threshLevels(iThresh);
            s = noiseLevels(iNoise);
            thresholdNoisy = thresholdTrue+randn(length(x),1)*s;
            thresholdNoisy = round(thresholdNoisy*10)/10;
            % threshold cannot be negative or greater than 31.
            thresholdNoisy = max(0,min(31,thresholdNoisy));
            threshes(iBoot,iThresh,iNoise) = nanmean(thresholdNoisy);
            
            y = x<thresholdNoisy; % stay below threshold; skip above threshold
            y(x==thresholdNoisy) = rand(sum(double(x==thresholdNoisy)),1)<0.5; % at threshold, throw coin

            th(iBoot,iThresh,iNoise) = heavisidefit(x,y);
            b = sigmoidfit(x,y);
            ts(iBoot,iThresh,iNoise) = b(1);
            tsh(iBoot,iThresh,iNoise) = fitHeavisideSigmoidHybrid(x,y);
            
            pct = prog(iBoot,iThresh,iNoise)/numel(th)*100;
            
            %Display progress.
            if prog(iBoot,iThresh,iNoise)==1
                t1 = clock;
                elapsed = etime(t1,t0);
                secRemain = elapsed*numel(th);
                minRemain = secRemain/60;
                hrRemain = minRemain/60;
                fprintf('\n')
                fprintf('Simulating. %.1fs (%.1fmin/%.1fh) until complete...',secRemain,minRemain,hrRemain);
                fprintf('\n')
            end
            if mod(pct,1)==0
                fprintf('.')
            end
            if mod(pct,10)==0
                t1 = clock;
                elapsed = etime(t1,t0);
                secRemain = (elapsed./prog(iBoot,iThresh,iNoise))*(numel(th)-prog(iBoot,iThresh,iNoise));
                minRemain = secRemain/60;
                hrRemain = minRemain/60;
                fprintf('\n')
                fprintf('%.1f%% Complete. %.1fs Elapsed. %.1fs (%.1fmin/%.1fh) Remain.', pct,elapsed,secRemain,minRemain,hrRemain);
                fprintf('\n')
            end
        end
    end
end
fprintf('\n')

%%
% Plot the simulation.

for iNoise=1:nNoise
    subplot(3,nNoise,iNoise)
    thresh = threshes(:,:,iNoise);
    dev = th(:,:,iNoise)-thresh;
    
    h = histcn([thresh(:) dev(:)],threshLevels,-10:10);
    S = repmat(nansum(h,2),[1 size(h,2)]);
    imagesc(-10:10,threshLevels,h./S);
    title(sprintf('\\sigma=%.2f',noiseLevels(iNoise)));
    ylabel(sprintf('\\mu'))
    xlabel(sprintf('Heaviside fit - \\mu'))
    axis xy
    
    mid = thresh>14.5 & thresh<15.5;
    SEM = nanstd(dev(mid));
    text(10,15,sprintf('SE=%.2f',SEM),'horizontalalignment','right','color','w')
    
    subplot(3,nNoise,nNoise+iNoise)
    thresh = threshes(:,:,iNoise);
    dev = ts(:,:,iNoise)-thresh;
    
    h = histcn([thresh(:) dev(:)],threshLevels,-10:10);
    S = repmat(nansum(h,2),[1 size(h,2)]);
    imagesc(-10:10,threshLevels,h./S);
    title(sprintf('\\sigma=%.2f',noiseLevels(1)));
    ylabel(sprintf('\\mu'))
    xlabel(sprintf('Sigmoid fit - \\mu'))
    axis xy
    
    mid = thresh>14.5 & thresh<15.5;
    SEM = nanstd(dev(mid));
    text(10,15,sprintf('SE=%.2f',SEM),'horizontalalignment','right','color','w')
    
    subplot(3,nNoise,2*nNoise+iNoise)
    thresh = threshes(:,:,iNoise);
    dev = tsh(:,:,iNoise)-thresh;
    
    h = histcn([thresh(:) dev(:)],threshLevels,-10:10);
    S = repmat(nansum(h,2),[1 size(h,2)]);
    imagesc(-10:10,threshLevels,h./S);
    title(sprintf('\\sigma=%.2f',noiseLevels(1)));
    ylabel(sprintf('\\mu'))
    xlabel(sprintf('Hybrid fit - \\mu'))
    axis xy
    
    mid = thresh>14.5 & thresh<15.5;
    SEM = nanstd(dev(mid));
    text(10,15,sprintf('SE=%.2f',SEM),'horizontalalignment','right','color','w')
end
%%
colormap jet
saveas(gcf, 'Heaviside_vs_Sigmoid_Comparison.fig','fig')
saveas(gcf, 'Heaviside_vs_Sigmoid_Comparison.jpg','jpg')
colormap bone
saveas(gcf, 'Heaviside_vs_Sigmoid_Comparison-bone.fig','fig')
saveas(gcf, 'Heaviside_vs_Sigmoid_Comparison-bone.jpg','jpg')
