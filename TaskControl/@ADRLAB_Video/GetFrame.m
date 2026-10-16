function IM = GetFrame(V)

%trigger(V.camera);
%IM=getdata(V.camera,1,'uint8');

IM = getsnapshot(V.camera);

end