function WriteKilosortFormat = DeleteKSFilesKeepBinary(dataBinaryFile)

WriteKilosortFormat = 1;

if ~isempty(dataBinaryFile) > 0
    if dataBinaryFile(1).bytes > 0
        WriteKilosortFormat = false;
        warning('%s already exists. Deleting all files except the binary', dataBinaryFile.folder);
        ksFolder = dir(dataBinaryFile.folder);
        for iK = 1:length(ksFolder)
            if strcmp(ksFolder(iK).name, '.') || strcmp(ksFolder(iK).name, '..')
                continue
            end
            
            if (~ksFolder(iK).isdir && ~strcmp(ksFolder(iK).name, dataBinaryFile.name))
                delete(fullfile(ksFolder(iK).folder, ksFolder(iK).name))
            end
        end
    end
end