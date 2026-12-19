function set_seed(s)
%SET_SEED  Reproducible RNG on both MATLAB and Octave.
try
    rng(s, 'twister');
catch
    rand('twister', s); %#ok<RAND>
    randn('state', s);  %#ok<RAND>
end
end
