function GetBaseFrame(V)

figure;

done = false;
while ~done
    IM = V.GetFrame;
    h = imshow(IM);
    button = questdlg('Base frame OK?');
    switch button
        case 'Yes'
            done = true;
        case 'No'
            done = false;
        case 'cancel'
            error('Quit Baseframe');
    end
end

V.baseFrame = IM;
hFig = get(get(h,'parent'),'parent');

close(hFig);