function  ResetCamera

global CameraWinVideoObject

if ~isempty(CameraWinVideoObject) && isvalid(CameraWinVideoObject)
	stop(CameraWinVideoObject);
end

delete(CameraWinVideoObject);

end

