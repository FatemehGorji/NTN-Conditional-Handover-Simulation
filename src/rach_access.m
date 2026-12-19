function res = rach_access(cfg, req_t)
%RACH_ACCESS  Contention-based random access for a set of simultaneous requests.
%   Every request picks one of cfg.rach_preambles at the next RACH occasion.
%   A preamble chosen by exactly one UE succeeds; otherwise the UEs collide, back
%   off for a random number of occasions and retry, up to cfg.rach_max_att times.
%   (RACH-less handover, available in Rel-17 NTN, is NOT modelled.)
n = numel(req_t);
res.done_t = nan(n,1);
res.attempts = zeros(n,1);
res.ok = false(n,1);
res.retry_t = zeros(0,1);
res.peak_ro = 0;
if n == 0, return; end
P = cfg.rach_preambles; Tro = cfg.rach_period_s;
ro_next = ceil(req_t(:)/Tro);
active  = true(n,1);
retry = zeros(max(4*n,16),1); nr = 0;
while any(active)
    k   = min(ro_next(active));
    idx = find(active & ro_next == k);
    res.peak_ro = max(res.peak_ro, numel(idx));
    pre = randi(P, numel(idx), 1);
    cnt = accumarray(pre, 1, [P 1]);
    won = cnt(pre) == 1;
    res.attempts(idx) = res.attempts(idx) + 1;
    iw = idx(won);
    res.ok(iw) = true;
    res.done_t(iw) = k*Tro + cfg.rach_proc_s;
    active(iw) = false;
    il = idx(~won);
    if ~isempty(il)
        if nr + numel(il) > numel(retry), retry = [retry; zeros(numel(retry),1)]; end
        retry(nr+1:nr+numel(il)) = k*Tro;
        nr = nr + numel(il);
        done = res.attempts(il) >= cfg.rach_max_att;
        active(il(done)) = false;
        keep = il(~done);
        ro_next(keep) = k + randi(cfg.rach_backoff_ro, numel(keep), 1);
    end
end
res.retry_t = retry(1:nr);
end
