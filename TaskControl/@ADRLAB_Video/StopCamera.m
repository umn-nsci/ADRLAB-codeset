function StopCamera(V)

if ~isempty(V.camera) && isvalid(V.camera)
    closepreview(V.camera);
    stop(V.camera);
    
    delete(V.camera);
end

end