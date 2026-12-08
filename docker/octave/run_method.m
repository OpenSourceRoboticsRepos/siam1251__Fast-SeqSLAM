function run_method(method, datadir, skip, nmax, ds, N, outdir)
    % OSRR replication driver (GNU Octave, headless).
    % method = 'fast'  : Fast-SeqSLAM (repo code: fast_seqSlam/openSeqSLAM.m -> HOG +
    %                    FLANN kd-tree ANN difference matrix + greedy sequence search)
    % method = 'seqslam': original OpenSeqSLAM (Suenderhauf 2013, OpenSLAM-org repo)
    % Nordland 64x32 grayscale 1 fps, spring (reference) vs winter (query),
    % images 1:skip:nmax. Prints per-stage times and PR metrics.
    if ischar(skip), skip = str2double(skip); end
    if ischar(nmax), nmax = str2double(nmax); end
    if ischar(ds), ds = str2double(ds); end
    if ischar(N), N = str2double(N); end
    pkg load image
    warning('off', 'Octave:shadowed-function');   % OpenSeqSLAM's demo.m shadows Octave's demo
    if ~exist(outdir, 'dir'), mkdir(outdir); end
    rand('seed', 0); randn('seed', 0);
    switch method
        case 'fast'
            here = pwd; cd('/opt/fast-seqslam/demo');     % repo demo/defaultParameters.m
            params = defaultParameters(); cd(here);       % (not addpath: demo/demo.m shadows Octave's demo)
            addpath('/opt/fast-seqslam/fast_seqSlam');
            addpath('/opt/fast-seqslam/flann');           % flann_*.m wrappers (repo)
            params.N = N;
            params.K = N;                 % FIX: params.K is used but never defined in the repo
            params.target_precision = 0.9;% FIX: params.target_precision is used but never defined
            params.matching.ds = ds;
            params.matching.load = 0; params.matching.save = 1;
            params.differenceMatrix.load = 0; params.differenceMatrix.save = 0;
        case 'seqslam'
            addpath('/opt/openseqslam/matlab');
            params = defaultParameters();
            params.matching.ds = ds;
            params.matching.load = 0;
            params.differenceMatrix.load = 0; params.differenceMatrix.save = 0;
            params.contrastEnhanced.load = 0; params.contrastEnhanced.save = 0;
        otherwise
            error('unknown method %s', method);
    end
    % shims must win over anything else (imresize lanczos3, extractHOGFeatures, table ...)
    addpath('/opt/octave_shims');
    addpath('/opt/fast_seqslam_mex');   % nearest_neighbors.mex built for Octave + libflann
    names = {'spring', 'winter'};
    for i = 1:2
        ds_ = struct();
        ds_.name = names{i};
        ds_.imagePath = fullfile(datadir, names{i});
        ds_.prefix = 'images-'; ds_.extension = '.png'; ds_.suffix = '';
        ds_.numberFormat = 5;
        ds_.imageSkip = skip;
        ds_.imageIndices = 1:skip:nmax;
        ds_.cellSize = [8 8];
        ds_.savePath = outdir;
        ds_.saveFile = sprintf('%s-%s-%d-%d-%d', method, names{i}, 1, skip, nmax);
        ds_.preprocessing.save = 0; ds_.preprocessing.load = 0;
        ds_.crop = [];
        if i == 1, d1 = ds_; else, d2 = ds_; end
    end
    params.dataset(1) = d1; params.dataset(2) = d2;
    params.savePath = outdir;
    t0 = tic;
    if strcmp(method, 'fast')
        results = openSeqSLAM(params);   % repo's own pipeline, which times each stage
        tp = results.time_preprocessing; td = results.time_differenceMatrix;
        tc = results.time_contrastEnhancement; tm = results.time_findMatches;
    else
        % same sequence as OpenSeqSLAM's openSeqSLAM.m, timed per stage
        t = tic; results = doPreprocessing(params); tp = toc(t);
        t = tic; results = doDifferenceMatrix(results, params); td = toc(t);
        t = tic; results = doContrastEnhancement(results, params); tc = toc(t);
        t = tic; results = doFindMatches(results, params); tm = toc(t);
    end
    total = toc(t0);
    m = pr_metrics(results.matches, 4);
    printf('[result] method=%s n=%d ds=%d N=%d total_s=%.1f prep_s=%.1f diff_s=%.1f contrast_s=%.1f match_s=%.1f acc=%.3f R@P100=%.3f R@P99=%.3f R@P95=%.3f AUC=%.3f\n', ...
        method, m.n, ds, N, total, tp, td, tc, tm, m.acc, m.r100, m.r99, m.r95, m.auc);
    matches = results.matches; P = m.P; R = m.R;
    save('-v7', fullfile(outdir, sprintf('%s_n%d_ds%d.mat', method, m.n, ds)), 'matches', 'P', 'R', 'total');
end
