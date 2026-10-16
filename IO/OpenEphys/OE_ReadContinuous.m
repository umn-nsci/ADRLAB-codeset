function [D] = OE_ReadContinuous(fd, options)

% EV = OE_ReadEvents(fd, options)
% fd = starting directory of record node

arguments
    fd = pwd;
    options.channel = [];
    options.mmap = false;
end

% read structure.oebin
[J, OE_fd] = OE_ReadOEbin(fd);

% folder where the continuous is
CTfn = fullfile(OE_fd, "continuous", J.continuous.folder_name);
nCh = J.continuous.num_channels;

% get the data
TS = readNPY(fullfile(CTfn, "timestamps.npy"));
if isempty(options.channel)
    if options.mmap
        data = memmapfile(fullfile(CTfn, "continuous.dat"), format="int16");
        D.TS = TS;
        D.nCh = nCh;
        D.data = data;
    else
        fid = fopen(fullfile(CTfn, "continuous.dat"));  assert(~isempty(fid));
        fseek(fid, 0, "bof");
        data = fread(fid, [nCh inf], "*int16", "ieee-le");
        fclose(fid);
        D = tsd(TS, data');
    end
else
    assert(isscalar(options.channel));
    fid = fopen(fullfile(CTfn, "continuous.dat"));  assert(~isempty(fid));
    fseek(fid, (options.channel-1) * 2, "bof");
    data = fread(fid, inf, "*int16", (nCh-1) * 2, "ieee-le");
    fclose(fid);
    D = tsd(TS, data);
end
