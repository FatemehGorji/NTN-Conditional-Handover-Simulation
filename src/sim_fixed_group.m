function S = sim_fixed_group(cfg, N, sch)
%SIM_FIXED_GROUP  Quasi-earth-fixed cell: N UEs must all leave the old cell at T_end.
%   sch.type = 'baseline'  per-UE preparation (MR + req/ack + reconf + complete);
%                          execution is detected only after the old cell is gone
%                          (TTT + jitter after T_end)  [ASSUMED baseline behaviour]
%   sch.type = 'group'     one group preparation (batched req/ack, one group-cast
%                          reconfiguration, one complete per UE, no MR because the
%                          network knows the end time); execution times are staggered
%                          over a window sch.W (s) in an order given by sch.order
%                          ('random' | 'location' | 'payload').          [ASSUMED]
%   Metrics are per scenario instance; average them over several seeds.
M = msg_def();
T_end = cfg.fx_dwell_s;
payload = exp(randn(N,1));                  % relative traffic volume per UE (log-normal)
rad = cfg.R_km*sqrt(rand(N,1));             % radial position in the cell
rows = @(t, type, n, b) [t(:), type*ones(numel(t),1), n*ones(numel(t),1), b*ones(numel(t),1)];
ev = zeros(0,4);

if strcmp(sch.type, 'baseline')
    tp = T_end - cfg.fx_prep_lead_s*(1 + rand(N,1));
    ev = [ev; rows(tp, M.MR, 1, M.bytes(M.MR)); rows(tp, M.HOREQ, 1, M.bytes(M.HOREQ)); ...
              rows(tp, M.HOACK, 1, M.bytes(M.HOACK)); ...
              rows(tp, M.RECONF, 1, M.bytes(M.RECONF)+M.reconf_bytes_per_cfg); ...
              rows(tp, M.RECONF_COMPLETE, 1, M.bytes(M.RECONF_COMPLETE))];
    t_exec = T_end + cfg.ttt_s + 0.1*rand(N,1);
else
    G  = sch.G;  ng = ceil(N/G);
    tg = T_end - 1.5*cfg.fx_prep_lead_s;
    ev = [ev; rows(tg, M.HOREQ, ng, ng*M.bytes(M.HOREQ)); rows(tg, M.HOACK, ng, ng*M.bytes(M.HOACK)); ...
              rows(tg, M.RECONF, ng, ng*(M.bytes(M.RECONF)+M.reconf_bytes_per_cfg)); ...
              rows(tg + cfg.fx_complete_spread_s*rand(N,1), M.RECONF_COMPLETE, 1, M.bytes(M.RECONF_COMPLETE))];
    switch sch.order
        case 'location', [~, o] = sort(rad, 'descend');    % cell-edge UEs first
        case 'payload',  [~, o] = sort(payload, 'ascend'); % light users first
        otherwise,       o = randperm(N)';
    end
    rank = zeros(N,1);  rank(o) = (1:N)';
    if sch.W <= 0
        t_exec = (T_end - cfg.fx_margin_s) * ones(N,1);
    else
        t_exec = T_end - cfg.fx_margin_s - sch.W + sch.W*(rank - 0.5)/N;
    end
end
ev = [ev; rows(t_exec, M.EARLY, 1, M.bytes(M.EARLY)); rows(t_exec, M.SYNC, 1, M.bytes(M.SYNC)); ...
          rows(t_exec, M.HOSUCC, 1, M.bytes(M.HOSUCC)); rows(t_exec, M.SNST, 1, M.bytes(M.SNST))];

rr = rach_access(cfg, t_exec);
if ~isempty(rr.retry_t)
    nre = numel(rr.retry_t);
    ev = [ev; rr.retry_t, M.RACHRETRY*ones(nre,1), ones(nre,1), M.bytes(M.RACHRETRY)*ones(nre,1)];
end
done = rr.done_t;
done(~rr.ok) = min(t_exec(~rr.ok), T_end) + cfg.t_reest;     % failed access -> re-establishment
intr = done - min(t_exec, T_end);                            % time without service

bins = floor(ev(:,1)/cfg.load_bin_s) + 1;
loadv = accumarray(bins, ev(:,3));
msgs = sum(ev(:,3));  uu = sum(ev(M.plane(ev(:,2)) == 1, 3));
S.peak_load   = max(loadv);
S.peak_ro     = rr.peak_ro;
S.rach_fail_pct = 100*mean(~rr.ok);
S.delay_ms    = 1000*mean(rr.done_t(rr.ok) - t_exec(rr.ok));
S.intr_ms     = 1000*mean(intr);
S.intr_w_ms   = 1000*sum(payload.*intr)/sum(payload);
S.msgs_per_ue = msgs/N;  S.uu_per_ue = uu/N;  S.xn_per_ue = (msgs-uu)/N;
S.lead_s      = mean(T_end - t_exec);
S.loadv       = loadv;
end
