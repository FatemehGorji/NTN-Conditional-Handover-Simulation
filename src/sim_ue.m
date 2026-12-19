function out = sim_ue(cfg, sch, ctx)
%SIM_UE  Run one scheme for one UE and log every signalling message.
%   State machine per time step:
%     1. a pending (legacy / reactive) HO command is delivered, or lost if the serving
%        link is below Qout -> failure
%     2. scheme specific preparation and execution triggers
%     3. execution (sync + RACH request), ping-pong bookkeeping
%     4. out-of-sync timer -> radio link failure -> re-establishment
%   Event log rows: [time, msg_type, count, bytes].
M    = msg_def();
nT   = numel(ctx.t);  C = cfg.n_cells;  dt = cfg.dt;  R = cfg.R_km;
Qout = cfg.Qout_dbm;  kind = sch.kind;  K = sch.K;
isCHO = ~strcmp(kind, 'HO');

[~, serving] = max(ctx.raw(1,:));
prepared = false(1, C);  prep_t = -inf(1, C);
ev = zeros(256, 4);  ne = 0;
req_t = zeros(64,1); req_type = zeros(64,1); nreq = 0;   % RACH requests (1 exec, 2 re-est)
n_ok = 0; n_fail = 0; n_pp = 0; n_react = 0; n_stale = 0;
outage_t = 0; out_run = 0; res_s = 0;
blocked_until = -inf; reest_pending = false;
pend_on = false; pend_tgt = 0; pend_cmd = 0;
ttt_c = 0; ttt_t0 = 0;
prev_cell = 0; last_exec_t = -inf;
hist = zeros(nT,1);
exec_t = zeros(64,1); exec_ft = zeros(64,2); nex = 0;
nlast = nT;

for n = 1:nT
    time = ctx.t(n);

    % ---- re-establishment after RLF -------------------------------------------
    if reest_pending
        if time >= blocked_until
            [~, serving] = max(ctx.raw(n,:));
            [ev, ne] = logev(ev, ne, time, M.REEST, 3, 3*M.bytes(M.REEST));
            [ev, ne] = logev(ev, ne, time, M.CTXFETCH, 1, M.bytes(M.CTXFETCH));
            nreq = nreq + 1; req_t(nreq) = time; req_type(nreq) = 2;
            reest_pending = false; out_run = 0;
        else
            outage_t = outage_t + dt; hist(n) = 0; continue;
        end
    end

    % ---- stale configurations are released by the network ----------------------
    stale = prepared & (time - prep_t > cfg.t_valid);
    if any(stale)
        for c = find(stale)
            [ev, ne] = logev(ev, ne, time, M.CANCEL, 1, M.bytes(M.CANCEL));
            n_stale = n_stale + 1;
        end
        prepared(stale) = false;
    end
    res_s = res_s + sum(prepared)*dt;       % configuration-seconds of reserved target resources

    Fr = ctx.F(n,:);  Raw = ctx.raw(n,:);
    exec_tgt = 0; via_cmd = false; rlf_now = false;

    % ---- 1. pending command -----------------------------------------------------
    if pend_on && time >= pend_cmd
        if Raw(serving) >= Qout
            [ev, ne] = logev(ev, ne, time, M.HOREQ, 1, M.bytes(M.HOREQ));
            [ev, ne] = logev(ev, ne, time, M.HOACK, 1, M.bytes(M.HOACK));
            [ev, ne] = logev(ev, ne, time, M.RECONF, 1, M.bytes(M.RECONF)+M.reconf_bytes_per_cfg);
            exec_tgt = pend_tgt; via_cmd = true;
        else
            rlf_now = true;                 % command could not be delivered
        end
        pend_on = false;
    end

    % ---- 2. scheme specific triggers ---------------------------------------------
    if ~pend_on && exec_tgt == 0 && ~rlf_now
        switch kind
            case {'HO', 'CHO_RSRP'}
                Fn = Fr; Fn(serving) = -inf;
                if strcmp(kind, 'CHO_RSRP') && ~any(prepared)
                    cand = find(Fn > Fr(serving) - cfg.cho_prep_offset_db);
                    if ~isempty(cand)
                        [~, o] = sort(Fn(cand), 'descend');
                        cand = cand(o(1:min(K, numel(o))));
                        [ev, ne, prepared, prep_t] = do_prepare(ev, ne, prepared, prep_t, cand, time, M);
                    end
                end
                [fb, cb] = max(Fn);
                if fb > Fr(serving) + cfg.a3_offset_db
                    if cb == ttt_c
                        if time - ttt_t0 >= cfg.ttt_s
                            ttt_c = 0;
                            if isCHO && prepared(cb)
                                exec_tgt = cb;
                            else
                                [ev, ne] = logev(ev, ne, time, M.MR, 1, M.bytes(M.MR));
                                pend_on = true; pend_tgt = cb; pend_cmd = time + cfg.t_ho_prep;
                                if isCHO, n_react = n_react + 1; end
                            end
                        end
                    else
                        ttt_c = cb; ttt_t0 = time;
                    end
                else
                    ttt_c = 0;
                end

            case {'CHO_LOC', 'CHO_TIME'}
                if serving < C
                    nxt = serving + 1;
                    d1 = ctx.Dp(n, serving);  d2 = ctx.Dp(n, nxt);
                    half = sqrt(max(R^2 - ctx.y_p^2, 0));
                    Tleft = (ctx.xu_p - ctx.Xp(n, serving) + half) / cfg.v_kms;
                    if strcmp(kind, 'CHO_LOC')
                        prepcond = d1 >= cfg.loc_prep_km - sch.jit_prep*ctx.u_jit && ctx.Xp(n,serving) > ctx.xu_p && d2 <= R;
                        L1 = cfg.L1_km - sch.jit*ctx.u_jit;
                        execcond = d1 >= L1 && d2 <= cfg.L2_km;
                    else
                        prepcond = Tleft <= cfg.time_prep_lead_s + sch.jit_prep*ctx.u_jit && d2 <= R;
                        execcond = Tleft <= cfg.time_exec_margin_s + sch.jit*ctx.u_jit && d2 <= R;
                    end
                    if ~prepared(nxt) && prepcond
                        cand = nxt:min(serving+K, C);
                        cand = cand(~prepared(cand));
                        [ev, ne, prepared, prep_t] = do_prepare(ev, ne, prepared, prep_t, cand, time, M);
                    end
                    if execcond
                        if prepared(nxt)
                            exec_tgt = nxt;
                        else
                            [ev, ne] = logev(ev, ne, time, M.MR, 1, M.bytes(M.MR));
                            pend_on = true; pend_tgt = nxt; pend_cmd = time + cfg.t_ho_prep;
                            n_react = n_react + 1;
                        end
                    end
                end
        end
    end

    % ---- 3. execution ---------------------------------------------------------------
    if exec_tgt > 0
        if isCHO && ~via_cmd
            [ev, ne] = logev(ev, ne, time, M.EARLY, 1, M.bytes(M.EARLY));
        end
        [ev, ne] = logev(ev, ne, time, M.SYNC,   1, M.bytes(M.SYNC));
        [ev, ne] = logev(ev, ne, time, M.HOSUCC, 1, M.bytes(M.HOSUCC));
        [ev, ne] = logev(ev, ne, time, M.SNST,   1, M.bytes(M.SNST));
        nreq = nreq + 1; if nreq > numel(req_t), req_t(2*nreq)=0; req_type(2*nreq)=0; end
        req_t(nreq) = time; req_type(nreq) = 1;
        if prev_cell == exec_tgt && time - last_exec_t <= cfg.t_pp, n_pp = n_pp + 1; end
        nex = nex + 1; if nex > numel(exec_t), exec_t(2*nex)=0; exec_ft(2*nex,:)=0; end
        exec_t(nex) = time; exec_ft(nex,:) = [serving exec_tgt];
        prev_cell = serving; last_exec_t = time;
        serving = exec_tgt;  n_ok = n_ok + 1;
        prepared(exec_tgt) = false;
        if strcmp(kind, 'CHO_RSRP')          % baseline CHO cancels the unused candidates
            for c = find(prepared)
                [ev, ne] = logev(ev, ne, time, M.CANCEL, 1, M.bytes(M.CANCEL));
            end
            prepared(:) = false;
        end
        ttt_c = 0; out_run = 0;
    end

    % ---- 4. link monitoring ----------------------------------------------------------
    if Raw(serving) < Qout
        out_run = out_run + dt;  outage_t = outage_t + dt;
    else
        out_run = 0;
    end
    if out_run >= cfg.t_rlf, rlf_now = true; end
    if rlf_now
        n_fail = n_fail + 1;
        for c = find(prepared)
            [ev, ne] = logev(ev, ne, time, M.CANCEL, 1, M.bytes(M.CANCEL));
        end
        prepared(:) = false; pend_on = false; ttt_c = 0; out_run = 0;
        blocked_until = time + cfg.t_reest; reest_pending = true;
        hist(n) = 0; continue;
    end

    hist(n) = serving;
    if n_ok >= cfg.n_ho_target, nlast = n; break; end
end

out.ev = ev(1:ne, :);
out.req_t = req_t(1:nreq); out.req_type = req_type(1:nreq);
out.n_ok = n_ok; out.n_fail = n_fail; out.n_pp = n_pp; out.n_react = n_react; out.n_stale = n_stale;
out.outage_t = outage_t; out.res_s = res_s; out.sim_t = ctx.t(nlast);
out.hist = hist(1:nlast); out.t = ctx.t(1:nlast);
out.exec_t = exec_t(1:nex); out.exec_ft = exec_ft(1:nex,:);
end

% ------------------------------------------------------------------------------------
function [ev, ne] = logev(ev, ne, t, type, cnt, bytes)
ne = ne + 1;
if ne > size(ev,1), ev = [ev; zeros(size(ev,1),4)]; end
ev(ne,:) = [t type cnt bytes];
end

function [ev, ne, prepared, prep_t] = do_prepare(ev, ne, prepared, prep_t, cand, time, M)
%DO_PREPARE  One CHO preparation batch: 1 MR, a request/ack pair per target, 1 RRC
%   reconfiguration carrying all configurations, 1 reconfiguration-complete.
if isempty(cand), return; end
nc = numel(cand);
[ev, ne] = logev(ev, ne, time, M.MR, 1, M.bytes(M.MR));
[ev, ne] = logev(ev, ne, time, M.HOREQ, nc, nc*M.bytes(M.HOREQ));
[ev, ne] = logev(ev, ne, time, M.HOACK, nc, nc*M.bytes(M.HOACK));
[ev, ne] = logev(ev, ne, time, M.RECONF, 1, M.bytes(M.RECONF) + nc*M.reconf_bytes_per_cfg);
[ev, ne] = logev(ev, ne, time, M.RECONF_COMPLETE, 1, M.bytes(M.RECONF_COMPLETE));
prepared(cand) = true;  prep_t(cand) = time;
end
