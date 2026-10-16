% RRow RunTask

function RunTask(self)

% set up rat track figure first
[self.t,x,y,IM] = self.video.TrackRat;
self.video.ShowRat(IM, x, y);

self.next_restaurant = self.first_restaurant;

self.solar_arc_ArduinoObject.SendChar('r');
%self.solar_arc_last_step_time = clock;
self.solar_arc_this_step_time = self.solar_arc_step_time;
self.solar_arc_steps_taken = 0;   
self.arduinoObject.SendChar('C'); % 12 -> Intan 2
self.solar_arc_last_step_time = tic; % 4/23/25 cmg

self.RunTask@ADRLAB_Task();

self.arduinoObject.SendChar('C'); % 12 -> Intan 2

self.solar_arc_ArduinoObject.SendChar('c');
end