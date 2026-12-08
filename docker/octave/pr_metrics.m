function m = pr_metrics(matches, tol)
    % OSRR replication: precision/recall of place-recognition matches against
    % frame-aligned ground truth (Nordland: query i <-> reference i).
    % matches(:,1) = matched reference index (NaN = none), matches(:,2) = score
    % (min/second-min ratio; LOWER is a more confident match). A match is
    % correct if |matches(i,1) - i| < tol (same convention as the repo's
    % showPrecisionCurve, 'range' = 4). Recall = TP / #queries.
    n = size(matches, 1);
    gt = (1:n)';
    idx = matches(:,1); sc = matches(:,2);
    valid = ~isnan(idx) & ~isnan(sc);
    correct = valid & abs(idx - gt) < tol;
    thr = unique(sc(valid));
    P = zeros(numel(thr),1); R = P;
    for k = 1:numel(thr)
        pos = valid & sc <= thr(k);
        tp = sum(pos & correct);
        P(k) = tp / max(sum(pos),1);
        R(k) = tp / n;
    end
    m.n = n;
    m.acc = sum(correct) / n;             % recall at 0 threshold (all matches accepted)
    m.r100 = max([0; R(P >= 1 - 1e-12)]);
    m.r99 = max([0; R(P >= 0.99)]);
    m.r95 = max([0; R(P >= 0.95)]);
    [Rs, o] = sort([0; R]); Ps = [1; P]; Ps = Ps(o);
    m.auc = trapz(Rs, Ps);
    m.P = P; m.R = R;
end
