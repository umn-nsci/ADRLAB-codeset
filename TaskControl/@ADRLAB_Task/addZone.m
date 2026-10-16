% TASK CONTROL
% call as T.addZone(zonepoints, zonename)
% can handle circular zones (provide x,y,r)
% can handle polygonal zones (provide cell array of x list, y list)
% creates hashmap

function addZone(self, Z, ZN)

X = self.video.videoParms.Y;
Y = self.video.videoParms.X;

switch length(Z)
    case {0,1}
        error('Zone points list must have at least three variables');
    case 2 % polygonal zone
        x0 = Z{1}; y0 = Z{2};
        hashmask = inpolygon(X,Y,x0,y0);        
    case 3 % circular zone
        x0 = Z(1); y0 = Z(2); r = Z(3);
        hashmask = (x0-X).*(x0-X) + (y0-Y).*(y0-Y) < r.*r;
    otherwise
        error('Unkonwn zone mechanism');
end

self.zoneHash{end+1} = hashmask;
self.zoneNames{end+1} = ZN;