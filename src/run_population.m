function R = run_population(cfg, schemes)
%RUN_POPULATION  Monte-Carlo over runs x UEs for a list of schemes.
%   Each run draws cfg.n_ue stationary UEs (position, shadowing, GNSS/ephemeris
%   error). All schemes see the same UEs and channels. After the per-UE
%   simulation, all RACH requests of a scheme are resolved together so that
%   simultaneous handovers compete for preambles (signalling-storm effect).
%
%   Output R: .names, .kpi (names), .mean (nS x nK), .ci (95% half width),
%             .runs (nR x nK x nS per-run values), .load1 (load series of run 1)
M  = msg_def();
fn = kpi_names();  nK = numel(fn);
nS = numel(schemes);  nR = cfg.n_runs;
V  = nan(nR, nK, nS);
load1 = cell(1, nS);

for r = 1:nR
    set_seed(cfg.seed + 1000*r);
    xs = cfg.ue_x0_km + (rand(cfg.n_ue,1) - 0.5) * cfg.ue_spread_km;
    ys = (2*rand(cfg.n_ue,1) - 1) * cfg.y_max_km;
    ctx = cell(cfg.n_ue, 1);
    for u = 1:cfg.n_ue, ctx{u} = make_ue_context(cfg, xs(u), ys(u)); end

    for s = 1:nS
        set_seed(cfg.seed + 1000*r + s);
        evc = cell(cfg.n_ue,1);  rqc = cell(cfg.n_ue,1);
        ok = 0; fl = 0; pp = 0; re = 0; out_t = 0; sim_t = 0; res = 0;
        for u = 1:cfg.n_ue
            o = sim_ue(cfg, schemes(s), ctx{u});
            evc{u} = o.ev;  rqc{u} = [o.req_t, o.req_type];
            ok = ok + o.n_ok; fl = fl + o.n_fail; pp = pp + o.n_pp; re = re + o.n_react;
            out_t = out_t + o.outage_t; sim_t = sim_t + o.sim_t; res = res + o.res_s;
        end
        ev = vertcat(evc{:});  rq = vertcat(rqc{:});
        if isempty(rq), rq = zeros(0,2); end
        rr = rach_access(cfg, rq(:,1));
        isx = rq(:,2) == 1;
        rach_fail_exec = sum(~rr.ok & isx);
        if ~isempty(rr.retry_t)
            nre = numel(rr.retry_t);
            ev = [ev; rr.retry_t, M.RACHRETRY*ones(nre,1), ones(nre,1), M.bytes(M.RACHRETRY)*ones(nre,1)];
        end
        if isempty(ev), ev = zeros(0,4); end

        bins = floor(ev(:,1)/cfg.load_bin_s) + 1;
        loadv = accumarray(bins, ev(:,3));
        if r == 1, load1{s} = loadv; end
        msgs = sum(ev(:,3));
        uu   = sum(ev(M.plane(ev(:,2)) == 1, 3));
        xn   = msgs - uu;
        good = max(ok - rach_fail_exec, 1);
        dly  = rr.done_t(rr.ok) - rq(rr.ok,1);

        V(r,:,s) = [ (fl + rach_fail_exec)/max(ok + fl, 1), ...   % fail_rate
                      pp/max(ok,1), ...                           % pp_rate
                      msgs/good, uu/good, xn/good, ...            % messages per HO
                      sum(ev(:,4))/1000/good, ...                 % kB per HO
                      100*out_t/max(sim_t,eps), ...               % outage %
                      res/good, re/good, max(loadv), ...          % reserved cfg-s per HO, reactive per HO, peak load
                      100*sum(~rr.ok)/max(numel(rr.ok),1), ...    % RACH failure %
                      1000*mean_or_nan(dly), ok/cfg.n_ue ];       % RACH delay, HOs per UE
    end
end

R.names = {schemes.name};  R.kpi = fn;  R.runs = V;
R.mean = squeeze(mean(V, 1))';             % nS x nK
if nR > 1
    R.ci = 1.96 * squeeze(std(V, 0, 1))' / sqrt(nR);
else
    R.ci = zeros(nS, nK);
end
if nS == 1, R.mean = R.mean(:)'; R.ci = R.ci(:)'; end
R.load1 = load1;  R.cfg = cfg;
end

function m = mean_or_nan(x)
if isempty(x), m = NaN; else, m = mean(x); end
end
