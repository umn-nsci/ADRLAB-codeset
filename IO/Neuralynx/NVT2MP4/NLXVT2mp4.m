function NLXVT2mp4(fnIn,  varargin)

nX = 640;
nY = 480;
outputFormat = 'mp4'; % avi, mp4
maxFrames = []; % for debugging purposes.  If [] then write all frames.
process_varargin(varargin);

[fd, fn0, ~] = fileparts(fnIn);
switch outputFormat
    case 'avi'
        fnOut = fullfile(fd, [fn0, '.avi']);
        outputFormatVideoWriterCall = 'Grayscale AVI';
    case 'mp4'
        fnOut = fullfile(fd, [fn0, '.mp4']);
        outputFormatVideoWriterCall = 'MPEG-4';
    otherwise
        error('unknown output format');
end


assert(exist(fnIn, 'file'));
[T, PX, PY] = NLX_frame_Convert(fnIn);

[nP, nFrames] = size(PX);
assert(nFrames == length(T));
assert(nP == size(PY,1));
assert(nFrames == size(PY,2));

if ~isempty(maxFrames)
    nFrames = min(nFrames, maxFrames);
end


V = VideoWriter(fnOut, outputFormatVideoWriterCall);
fprintf('%s -> %s (%d frames), outputting in %s\n', ...
    fnIn, fnOut, nFrames, outputFormatVideoWriterCall);

open(V);
for iFrame = 1:nFrames
    thisFrame = zeros(nX, nY, 'uint8');
    for iP = 1:nP
        if PX(iP,iFrame)>0 && PY(iP,iFrame)>0
            thisFrame(PX(iP,iFrame), PY(iP,iFrame)) = 255;
        end
    end
    writeVideo(V, thisFrame);
end

close(V);
