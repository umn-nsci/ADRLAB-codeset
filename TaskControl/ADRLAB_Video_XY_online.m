ADRLAB_Video.ResetCamera;
V = ADRLAB_Video;
V.InitializeCamera;

%%
V.GetBaseFrame();

while true
    [t,x,y,IM] = V.TrackRat;
    imshow(IM);
    title(sprintf('%4d, %4d', x, y));
    pause;
end
%%
V.GetBaseFrame();
V.videoParms.useLED = false;
V.videoParms.areathresh = 0.0001;
pause;
while true
    [t,x,y,IM] = V.TrackRat;
    imshow(IM);
    title(sprintf('%4d, %4d', x, y));
    pause;
end

%%
delete(V);