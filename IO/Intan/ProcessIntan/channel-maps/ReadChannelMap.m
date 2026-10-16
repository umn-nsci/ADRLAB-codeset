function R = ReadChannelMap(fn)

eval(fileread(fn));
V = who; nV = length(V);
for iV = 1:nV
    R.(V{iV}) = eval(V{iV});
end