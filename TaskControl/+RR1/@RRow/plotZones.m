function plotZones(self)

figure; clf;
IM = self.video.GetFrame;
self.IM0 = IM;
imshow(IM);
hold on;

for iZ = 1:length(self.RR1_zones)
    mask = zeros(size(IM));
    for iCh = 1:3
        mask(:,:,iCh) = self.zoneHash{iZ} * self.RR1_zoneColors{iZ}(iCh);        
    end
    h = imshow(mask);
    h.AlphaData = zeros(size(self.zoneHash{iZ}));
    h.AlphaData(self.zoneHash{iZ}) = self.RR1_zoneColors{iZ}(4);
end

