function PythonifyVT(fnIn)

    [fd,fn,xt] = fileparts(fnIn);
    readFile = fullfile(fd, [fn, xt]);
    XY = load(readFile);

    assert(length(XY.x.data) == length(XY.y.data));
    assert(all(XY.x.time == XY.y.time));

    x.t = XY.x.time;
    x.d = XY.x.data;
    y.t = XY.y.time;
    y.d = XY.y.data;
    A = [x.t; x.d; y.d];

    fnOut = fullfile(fd, [fn, 'py', '.csv']);

    T = table(x.t, x.d, y.d, 'VariableNames', {'T', 'X','Y'});

    writetable(T, fnOut);
end