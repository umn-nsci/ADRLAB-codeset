function checkedChanMap = CheckChannelMapIsSorted(chanMap)

% Checks that the listed entries within the channel map have been run
% through the sorting function and appropriety pasted such that they are
% used within the channel map data.
%
% NOTE: THIS CHECKS THAT YOU HAVE RUN THE SORTING FUNCTION AND COPIED THE
% VALUES INTO THE APPROPRIATE PORTIONS OF THE CHANNEL MAP. IT --DOES NOT--
% VERIFY THAT THE SORTING YOU PERFORMED IS ACCURATE (THIS CAN ONLY BE DONE
% BY HAND BY THE USER).
%
% chanMap - The .txt channel map file name
% checkedChanMap - Has the sorting and copy/paste procedure been done?

% Load the channel map that is being used
eval(fileread(chanMap))

% Run the sorting based on the bottom worksheet of the channel map

[sortedSensor, sortedSensChan, sortedX, sortedY, sortedLetter] = ...
    OrderProbeChannels(IntanChanNum, HeadStageIntanNum, OmneticsProbeNum, ...
    CleanProbeNum, ProbeXLoc, ProbeYLoc, ProbeSensorNum, SensorChanNum, WantedProbeLettering);

% Check that the sorting outputs match the respective values in the channel
% map body
validLetter = isequal(sortedLetter,probeLetter);
validSensor = isequal(sortedSensor,sensor);
validSensChan = isequal(sortedSensChan,sensorChan);
validSortedX = isequal(sortedX,xcoords);
validSortedY = isequal(sortedY,ycoords);

checkedChanMap = validLetter && validSensor && validSensChan && validSortedX && validSortedY;