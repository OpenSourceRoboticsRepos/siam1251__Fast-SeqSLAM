function out = matlabpool(varargin)
    % OSRR replication shim: no Parallel Computing Toolbox; parfor runs serially in Octave.
    out = 0;
end
