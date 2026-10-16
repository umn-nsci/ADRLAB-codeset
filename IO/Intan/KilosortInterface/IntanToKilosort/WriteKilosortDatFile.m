function WriteKilosortDatFile(fpathIn, data_fname, chanMap_fname, varargin)
%fpathIn : RawDataDir\ratID\SSN, your raw data folder for your session
%data_fname : full file of the .dat file
%chanMap_fname : full file channel map

System = 'Intan';
SingleFileFormat = 0;
ConvertNlxToVoltage = 0;
AddSsn = 0;
process_varargin(varargin);

if SingleFileFormat
    ConvertRawToKiloSort_SingleFileFormat(fpathIn, data_fname, chanMap_fname);
else
    if strcmp(System, 'Neuralynx') %neuralynx raw files
        if ConvertNlxToVoltage
            ConvertRawToKiloSort_neuralynx_Voltaged(fpathIn, data_fname, ...
                chanMap_fname, 'AddSsn', AddSsn);
        else
            ConvertRawToKiloSort_neuralynx(fpathIn, data_fname, ...
                chanMap_fname, 'AddSsn', AddSsn);
        end
    else %intan raw files
        ConvertRawToKiloSort(fpathIn, data_fname, chanMap_fname);
    end
end

end