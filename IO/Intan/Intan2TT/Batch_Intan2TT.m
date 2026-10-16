function Batch_Intan2TT

    function s = make1_input(port, ch)
        s = sprintf('amp-%c-%03d.dat', port, ch);
    end

    function s = make1_output(port, ch)
        s = sprintf('TT-%c-%02d.intan_TT', port, ch);
    end

    function Do1Port(p)
        A = arrayfun(@make1_input, repmat(p, 1,32), 0:31, 'UniformOutput', false);
        A = reshape(A, 4, 8); A = A';
        T = arrayfun(@make1_output, repmat(p, 1, 8), 0:7, 'UniformOutput', false);
        
        for iT = 1:8
            Intan2TT(A(iT,:), T{iT}, 'fd_in', 'RAW', 'fd_out', 'CUTTING');
        end
    end

Do1Port('A');
Do1Port('C');
end