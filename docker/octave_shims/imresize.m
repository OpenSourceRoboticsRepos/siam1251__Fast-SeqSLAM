function B = imresize(A, sz, method)
    % OSRR replication shim (GNU Octave): the Octave image package imresize has no
    % 'lanczos3'/'lanczos2' (used by the sample configs). This re-implements
    % MATLAB's separable imresize (kernel contributions with antialiasing when
    % shrinking, symmetric boundary) for 'lanczos3', 'lanczos2', 'bicubic',
    % 'bilinear', 'nearest'. sz is [rows cols] or a scalar scale.
    if nargin < 3, method = 'bicubic'; end
    in = [size(A,1) size(A,2)];
    if isscalar(sz)
        out = ceil(in * sz); scale = [sz sz];
    else
        out = sz(1:2);
        if isnan(out(1)), out(1) = ceil(in(1) * out(2) / in(2)); end
        if isnan(out(2)), out(2) = ceil(in(2) * out(1) / in(1)); end
        scale = out ./ in;
    end
    cls = class(A);
    if isequal(out, in)
        B = A; return;
    end
    switch lower(method)
        case 'lanczos3', k = @(x) lanczos(x, 3); w = 6;
        case 'lanczos2', k = @(x) lanczos(x, 2); w = 4;
        case {'bicubic', 'cubic'}, k = @cubic; w = 4;
        case {'bilinear', 'linear', 'triangle'}, k = @(x) (1+x).*((-1<=x)&(x<0)) + (1-x).*((0<=x)&(x<=1)); w = 2;
        case {'nearest', 'box'}, k = @(x) double((-0.5<=x)&(x<0.5)); w = 1;
        otherwise, error(['imresize shim: unsupported method ' method]);
    end
    antialias = ~any(strcmpi(method, {'nearest', 'box'}));
    B = double(A);
    [~, order] = sort(scale);
    for d = order
        B = resizeDim(B, d, out(d), scale(d), k, w, antialias);
    end
    if strcmp(cls, 'uint8')
        B = uint8(min(max(round(B), 0), 255));
    elseif strcmp(cls, 'uint16')
        B = uint16(min(max(round(B), 0), 65535));
    elseif islogical(A)
        B = B > 0.5;
    else
        B = cast(B, cls);
    end
end

function B = resizeDim(A, d, outLen, scale, k, w, antialias)
    inLen = size(A, d);
    if scale < 1 && antialias
        h = @(x) scale * k(scale * x); kw = w / scale;
    else
        h = k; kw = w;
    end
    x = (1:outLen)';
    u = x / scale + 0.5 * (1 - 1 / scale);
    left = floor(u - kw / 2);
    P = ceil(kw) + 2;
    ind = bsxfun(@plus, left, 0:P-1);
    wt = h(bsxfun(@minus, u, ind));
    wt = bsxfun(@rdivide, wt, sum(wt, 2));
    aux = [1:inLen, inLen:-1:1];
    ind = aux(mod(ind - 1, numel(aux)) + 1);
    keep = any(wt ~= 0, 1);
    wt = wt(:, keep); ind = ind(:, keep);
    perm = [d, setdiff(1:ndims(A), d)];
    Ap = permute(A, perm); sz = size(Ap);
    Ap = reshape(Ap, sz(1), []);
    Bp = zeros(outLen, size(Ap, 2));
    for j = 1:size(wt, 2)
        Bp = Bp + bsxfun(@times, wt(:, j), Ap(ind(:, j), :));
    end
    sz(1) = outLen;
    B = ipermute(reshape(Bp, sz), perm);
end

function f = lanczos(x, a)
    f = (sin(pi*x) .* sin(pi*x/a) + eps) ./ ((pi^2 * x.^2 / a) + eps);
    f = f .* (abs(x) < a);
end

function f = cubic(x)
    ax = abs(x); ax2 = ax.^2; ax3 = ax.^3;
    f = (1.5*ax3 - 2.5*ax2 + 1) .* (ax <= 1) + ...
        (-0.5*ax3 + 2.5*ax2 - 4*ax + 2) .* ((1 < ax) & (ax <= 2));
end
