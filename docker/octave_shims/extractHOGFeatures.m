function [features, visualization] = extractHOGFeatures(I, varargin)
    % OSRR replication shim (GNU Octave): re-implementation of MATLAB Computer Vision
    % Toolbox extractHOGFeatures(I, 'CellSize', c) with MATLAB's defaults:
    % BlockSize [2 2], BlockOverlap ceil(BlockSize/2), NumBins 9, unsigned
    % orientation (0..180 deg), centred [-1 0 1] gradients, trilinear vote
    % interpolation (spatial bilinear between cell centres + linear between bins),
    % L2-Hys block normalisation (clip 0.2). Returns a 1 x M single row vector.
    % Not bit-identical to MATLAB (exact boundary handling differs).
    cellSize = [8 8]; blockSize = [2 2]; numBins = 9; signed = false; overlap = [];
    for k = 1:2:numel(varargin)
        switch lower(varargin{k})
            case 'cellsize', cellSize = varargin{k+1};
            case 'blocksize', blockSize = varargin{k+1};
            case 'blockoverlap', overlap = varargin{k+1};
            case 'numbins', numBins = varargin{k+1};
            case 'usesignedorientation', signed = logical(varargin{k+1});
        end
    end
    if isempty(overlap), overlap = ceil(blockSize/2); end
    if size(I,3) == 3, I = rgb2gray(I); end
    if isinteger(I), I = double(I) / double(intmax(class(I))); else, I = double(I); end
    [h, w] = size(I);
    % centred gradients, forward/backward differences at borders
    gx = zeros(h, w); gy = zeros(h, w);
    gx(:, 2:end-1) = I(:, 3:end) - I(:, 1:end-2);
    gx(:, 1) = I(:, 2) - I(:, 1); gx(:, end) = I(:, end) - I(:, end-1);
    gy(2:end-1, :) = I(3:end, :) - I(1:end-2, :);
    gy(1, :) = I(2, :) - I(1, :); gy(end, :) = I(end, :) - I(end-1, :);
    mag = sqrt(gx.^2 + gy.^2);
    ang = atan2d(-gy, gx);
    if signed, range = 360; ang(ang < 0) += 360; else range = 180; ang(ang < 0) += 180; ang(ang >= 180) -= 180; end
    nCells = floor([h w] ./ cellSize);
    if any(nCells < blockSize)
        features = zeros(1, 0, 'single'); visualization = []; return;
    end
    H = zeros(nCells(1), nCells(2), numBins);
    binW = range / numBins;
    % orientation interpolation
    b = ang / binW - 0.5;
    b0 = floor(b); wb1 = b - b0; wb0 = 1 - wb1;
    b0m = mod(b0, numBins) + 1; b1m = mod(b0 + 1, numBins) + 1;
    % spatial interpolation (cell centres)
    [X, Y] = meshgrid(1:w, 1:h);
    cy = (Y - 0.5) / cellSize(1) - 0.5; cx = (X - 0.5) / cellSize(2) - 0.5;
    y0 = floor(cy); x0 = floor(cx); wy1 = cy - y0; wx1 = cx - x0; wy0 = 1 - wy1; wx0 = 1 - wx1;
    for dy = 0:1
        for dx = 0:1
            yy = y0 + dy + 1; xx = x0 + dx + 1;
            wy = wy0 * (dy == 0) + wy1 * (dy == 1);
            wx = wx0 * (dx == 0) + wx1 * (dx == 1);
            valid = yy >= 1 & yy <= nCells(1) & xx >= 1 & xx <= nCells(2);
            for db = 0:1
                if db == 0, bb = b0m; wbb = wb0; else, bb = b1m; wbb = wb1; end
                v = mag .* wy .* wx .* wbb;
                idx = sub2ind(size(H), yy(valid), xx(valid), bb(valid));
                H += reshape(accumarray(idx(:), v(valid)(:), [numel(H) 1]), size(H));
            end
        end
    end
    step = blockSize - overlap;
    nBlocks = floor((nCells - blockSize) ./ step) + 1;
    blockLen = prod(blockSize) * numBins;
    features = zeros(1, prod(nBlocks) * blockLen);
    k = 0;
    for bx = 1:nBlocks(2)
        for by = 1:nBlocks(1)
            r = (by-1)*step(1) + (1:blockSize(1));
            c = (bx-1)*step(2) + (1:blockSize(2));
            v = permute(H(r, c, :), [3 1 2]);
            v = v(:);
            v = v / sqrt(sum(v.^2) + eps);
            v = min(v, 0.2);
            v = v / sqrt(sum(v.^2) + eps);
            features(k + (1:blockLen)) = v;
            k += blockLen;
        end
    end
    features = single(features);
    visualization = [];
end
