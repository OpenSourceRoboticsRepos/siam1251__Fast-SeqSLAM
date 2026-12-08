function T = table(varargin)
    % OSRR replication shim (GNU Octave has no table class): Fast-SeqSLAM only builds
    % two-column tables of indices and converts them back with table2array, so a
    % plain numeric matrix [col1 col2 ...] is enough.
    T = [varargin{:}];
end
