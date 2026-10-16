classdef ADRLAB_Video < handle
	
	properties 
		camera
		videoParms
		videoFP
		trackingFP
		baseFrame
	end
	
	methods
		function V = ADRLAB_Video()
			V.camera = [];
			V.videoParms = [];
			V.videoFP = [];
			V.trackingFP = [];
			V.baseFrame = [];
			
			V.videoParms.mask = [];
			V.videoParms.startTime = tic;
			V.videoParms.level = 0.20;
			V.videoParms.useLED = true;

            V.videoParms.areathresh = 0;
		end
		
		function delete(V)
			V.CloseTrackingFP;
			V.CloseVideoFP;
			V.StopCamera;
		end
	end
	
	methods(Static)
		hFigure = ShowRat(IM, x, y);
		ResetCamera();
	end
	
end

