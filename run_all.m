function run_all(sel, quick)
%RUN_ALL  Run the experiments and write figures + tables to ./results
%   run_all            all experiments (about 10 min in MATLAB)
%   run_all('E3')      one experiment
%   run_all('all',1)   quick mode (few runs, for smoke-testing)
%
%   E1 main comparison of 5 schemes (failure, ping-pong, signalling, load, RACH)
%   E2 noise-free single-UE trace + noisy RSRP illustration (replaces V1-V3)
%   E3 tiers K and configuration lifetime: signalling saved vs resources reserved
%   E4 cross-track position: where fixed location thresholds break
%   E5 RSRP trigger tuning: failure vs ping-pong trade-off (why the paper's Table II
%      numbers depend on unreported parameters)
%   E6 signalling storm, earth-moving cells, clustered UEs
%   E7 signalling storm, quasi-earth-fixed cells, group handover
if nargin < 1, sel = 'all'; end
if nargin < 2, quick = false; end
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, 'src'));
outdir = fullfile(here, 'results');
if ~exist(outdir, 'dir'), mkdir(outdir); end
setup_graphics();
if strcmp(sel, 'all'), sel = {'E1','E2','E3','E4','E5','E6','E7'}; elseif ischar(sel), sel = {sel}; end
for i = 1:numel(sel)
    t0 = tic;
    switch sel{i}
        case 'E1', exp_E1(outdir, quick);
        case 'E2', exp_E2(outdir, quick);
        case 'E3', exp_E3(outdir, quick);
        case 'E4', exp_E4(outdir, quick);
        case 'E5', exp_E5(outdir, quick);
        case 'E6', exp_E6(outdir, quick);
        case 'E7', exp_E7(outdir, quick);
        otherwise, error('unknown experiment %s', sel{i});
    end
    fprintf('[%s finished in %.0f s]\n', sel{i}, toc(t0));
end
end

% =====================================================================================
function exp_E1(outdir, quick)
cfg = default_config();
if quick, cfg.n_runs = 3; cfg.n_ue = 10; end
S = make_schemes(3);
R = run_population(cfg, S);
short = {'HO','CHO','LOC-1','LOC-3','TIME-3'};
say(outdir, '\n=== E1: main comparison (%d runs x %d UEs, sigma_sf = %g dB) ===\n', cfg.n_runs, cfg.n_ue, cfg.sigma_sf_db);
print_table(outdir, R);
write_csv(fullfile(outdir, 'E1_kpis.csv'), R);
k = @(n) find(strcmp(R.kpi, n));
base = squeeze(R.runs(:, k('msgs_per_ho'), 2));
for s = [3 4 5]
    cur = squeeze(R.runs(:, k('msgs_per_ho'), s));
    red = 100*(1 - cur./base);
    say(outdir, 'signalling per successful HO, %s vs CHO baseline: %.1f %% reduction (95%% CI +/- %.1f)\n', ...
        R.names{s}, mean(red), 1.96*std(red)/sqrt(numel(red)));
end
c1 = squeeze(R.runs(:, k('msgs_per_ho'), 3)); c3 = squeeze(R.runs(:, k('msgs_per_ho'), 4));
red = 100*(1 - c3./c1);
say(outdir, 'tier effect only (same triggers), K=3 vs K=1: %.1f %% reduction (95%% CI +/- %.1f)\n', mean(red), 1.96*std(red)/sqrt(numel(red)));
fh = figure('visible','off','position',[100 100 1000 330]);
pl = {'fail_rate','pp_rate','msgs_per_ho'};  tt = {'HO failure rate','Ping-pong rate','Messages per successful HO'};
for p = 1:3
    subplot(1,3,p);
    bar(R.mean(:, k(pl{p})), 0.6, 'facecolor', [0.3 0.5 0.8]); hold on;
    errorbar(1:5, R.mean(:, k(pl{p})), R.ci(:, k(pl{p})), 'k.');
    set(gca, 'xtick', 1:5, 'xticklabel', short); title(tt{p}); grid on;
    try, set(gca,'XTickLabelRotation',30); catch, end
end
savefig(fh, outdir, 'E1_comparison');
end

% =====================================================================================
function exp_E2(outdir, quick) %#ok<INUSD>
cfg = default_config();
d = cfg; d.sigma_sf_db = 0; d.sigma_gnss_km = 0; d.sigma_eph_km = 0; d = finalize_config(d);
S = make_schemes(3);  idx = [1 3 4];  lab = {'Legacy HO','CHO location K=1','CHO location K=3'};
ctx = make_ue_context(d, 0, 0);
say(outdir, '\n=== E2: noise-free single UE on the ground track (replaces V1-V3) ===\n');
fh = figure('visible','off','position',[100 100 900 620]);
subplot(2,1,1);
tmax = 34; nn = find(ctx.t <= tmax);
plot(ctx.t(nn), ctx.D(nn, 2:6), 'linewidth', 1.2); hold on;
plot([0 tmax], [d.R_km d.R_km], 'k--'); plot([0 tmax], [d.L1_km d.L1_km], 'r:');
xlabel('time (s)'); ylabel('UE to cell-centre distance (km)'); title('Moving cells seen by a stationary UE (cells 2-6)');
ylim([0 60]); grid on;
subplot(2,1,2); col = {[0.5 0.5 0.5],[0.85 0.4 0.1],[0.1 0.4 0.8]}; hold on;
for i = 1:3
    o = sim_ue(d, S(idx(i)), ctx);
    nb = numel(o.t);
    cs = cumsum(accumarray(floor(o.ev(:,1)/d.dt)+1, o.ev(:,3), [nb 1]));
    stairs(o.t, cs, 'color', col{i}, 'linewidth', 1.6);
    say(outdir, '%-18s: %2d HOs, %3d messages, %.2f messages/HO, HO times (s): %s\n', lab{i}, o.n_ok, ...
        sum(o.ev(:,3)), sum(o.ev(:,3))/o.n_ok, mat2str(round(10*o.exec_t(1:3)')/10));
    tot(i) = sum(o.ev(:,3));
end
legend(lab, 'location', 'northwest'); xlabel('time (s)'); ylabel('cumulative messages');
title('Cumulative signalling for 12 handovers'); grid on;
savefig(fh, outdir, 'E2_deterministic');
say(outdir, 'K=3 vs K=1 (accounting only, no noise): %.1f %% fewer messages\n', 100*(1 - tot(3)/tot(2)));

% one noisy realisation: why RSRP triggers are fragile
set_seed(7);
ctx = make_ue_context(cfg, 0, 6);
fh = figure('visible','off','position',[100 100 900 420]); hold on;
tmax = 30; nn = find(ctx.t <= tmax);
plot(ctx.t(nn), ctx.F(nn, 2:5), 'linewidth', 1.1);
mk = {'ks','r^','bo'}; lab2 = {'Legacy HO','CHO baseline (RSRP)','CHO location K=3'};
y0 = min(min(ctx.F(nn,2:5))) - 1;
for i = 1:3
    sc = S([1 2 4]);  o = sim_ue(cfg, sc(i), ctx);
    e = o.exec_t(o.exec_t <= tmax);
    plot(e, (y0 - 2*i)*ones(size(e)), mk{i}, 'markersize', 7, 'markerfacecolor', 'none');
end
legend([{'cell 2','cell 3','cell 4','cell 5'}, lab2], 'location', 'northeastoutside');
xlabel('time (s)'); ylabel('filtered RSRP (dBm)');
title('Filtered RSRP of cells 2-5 and the instants at which each scheme hands over (one random realisation)');
grid on; savefig(fh, outdir, 'E2_rsrp_noisy');
end

% =====================================================================================
function exp_E3(outdir, quick)
cfg = default_config();  cfg.n_runs = 5; cfg.n_ue = 20;
if quick, cfg.n_runs = 2; cfg.n_ue = 6; end
Ks = 1:4;  Tv = [10 20 40];
msg = zeros(numel(Ks), numel(Tv)); rea = msg; res = msg; fal = msg;
for j = 1:numel(Tv)
    c = cfg; c.t_valid = Tv(j);
    for i = 1:numel(Ks)
        S = make_schemes(Ks(i));  R = run_population(c, S(4));
        kk = @(n) find(strcmp(R.kpi, n));
        msg(i,j) = R.mean(kk('msgs_per_ho'));  rea(i,j) = R.mean(kk('react_per_ho'));
        res(i,j) = R.mean(kk('res_cs_per_ho')); fal(i,j) = R.mean(kk('fail_rate'));
    end
end
say(outdir, '\n=== E3: tiers K and configuration lifetime (CHO location) ===\n');
for j = 1:numel(Tv)
    say(outdir, 'T_valid = %2d s | K=1..4 msgs/HO: %s | reserved cfg-s per HO: %s\n', ...
        Tv(j), mat2str(msg(:,j)',3), mat2str(res(:,j)',3));
end
fh = figure('visible','off','position',[100 100 800 330]); lab = arrayfun(@(x) sprintf('T valid = %d s', x), Tv, 'uniformoutput', false);
data = {msg, res};  tt = {'Messages per successful HO','Reserved configuration-seconds per HO'};
for p = 1:2
    subplot(1,2,p); plot(Ks, data{p}, '-o', 'linewidth', 1.4); grid on; xlabel('prepared tiers K'); title(tt{p});
    set(gca, 'xtick', Ks); if p == 1, legend(lab, 'location', 'northeast'); end
end
savefig(fh, outdir, 'E3_tiers');
end

% =====================================================================================
function exp_E4(outdir, quick)
cfg = default_config();  cfg.n_runs = 5; cfg.n_ue = 20;
if quick, cfg.n_runs = 2; cfg.n_ue = 6; end
ys = [0 6 12 15 18 20];  S0 = make_schemes(3);  S = S0([2 4 5]);
fr = zeros(numel(ys), 3); ou = fr;
for i = 1:numel(ys)
    c = cfg; c.y_max_km = ys(i);  R = run_population(c, S);
    fr(i,:) = R.mean(:, strcmp(R.kpi,'fail_rate'))';  ou(i,:) = R.mean(:, strcmp(R.kpi,'outage_pct'))';
end
say(outdir, '\n=== E4: cross-track spread of UEs (failure rate) ===\n');
say(outdir, 'y_max (km):        %s\n', mat2str(ys));
nm = {'CHO baseline (RSRP)','CHO location K=3','CHO time K=3'};
for s = 1:3, say(outdir, '%-20s %s\n', nm{s}, mat2str(round(1000*fr(:,s)')/1000)); end
fh = figure('visible','off','position',[100 100 900 340]);
subplot(1,2,1); plot(ys, 100*fr, '-o', 'linewidth', 1.4); grid on; xlabel('max cross-track offset (km)');
ylabel('HO failure rate (%)'); legend(nm, 'location', 'northwest'); title('Effect of cross-track offset');
subplot(1,2,2); plot(ys, ou, '-o', 'linewidth', 1.4); grid on; xlabel('max cross-track offset (km)');
ylabel('time out of sync (%)'); title('Service outage');
savefig(fh, outdir, 'E4_crosstrack');
end

% =====================================================================================
function exp_E5(outdir, quick)
cfg = default_config();  cfg.n_runs = 5; cfg.n_ue = 20;
if quick, cfg.n_runs = 2; cfg.n_ue = 6; end
a3 = [0 1 2 3 4 5 6];  sg = [3 5];  S0 = make_schemes(3);  S = S0([1 2 4]);
F = zeros(numel(a3), 3, 2);  P = F;
for q = 1:2
    for i = 1:numel(a3)
        c = cfg; c.a3_offset_db = a3(i); c.sigma_sf_db = sg(q); c = finalize_config(c);
        R = run_population(c, S);
        F(i,:,q) = R.mean(:, strcmp(R.kpi,'fail_rate'))';  P(i,:,q) = R.mean(:, strcmp(R.kpi,'pp_rate'))';
    end
end
say(outdir, '\n=== E5: A3 offset sweep (RSRP triggers) ===\n');
for q = 1:2
    say(outdir, 'sigma = %d dB, offsets %s\n', sg(q), mat2str(a3));
    say(outdir, '  HO  failure %s | ping-pong %s\n', mat2str(round(1000*F(:,1,q)')/1000), mat2str(round(1000*P(:,1,q)')/1000));
    say(outdir, '  CHO failure %s | ping-pong %s\n', mat2str(round(1000*F(:,2,q)')/1000), mat2str(round(1000*P(:,2,q)')/1000));
    say(outdir, '  LOC failure %.3f | ping-pong %.3f (independent of A3)\n', F(1,3,q), P(1,3,q));
end
fh = figure('visible','off','position',[100 100 950 340]);
subplot(1,2,1); hold on; sty = {'-o','-s'};
for q = 1:2
    plot(a3, 100*F(:,1,q), sty{q}, 'color', [0.5 0.5 0.5], 'linewidth', 1.3);
    plot(a3, 100*F(:,2,q), sty{q}, 'color', [0.85 0.4 0.1], 'linewidth', 1.3);
    plot(a3, 100*F(:,3,q), sty{q}, 'color', [0.1 0.4 0.8], 'linewidth', 1.3);
end
grid on; xlabel('A3 offset (dB)'); ylabel('HO failure rate (%)'); title('Failure grows with the A3 offset');
legend({'HO s=3','CHO s=3','LOC s=3','HO s=5','CHO s=5','LOC s=5'}, 'location', 'southeast');
subplot(1,2,2); hold on;
for q = 1:2
    plot(a3, 100*P(:,1,q), sty{q}, 'color', [0.5 0.5 0.5], 'linewidth', 1.3);
    plot(a3, 100*P(:,2,q), sty{q}, 'color', [0.85 0.4 0.1], 'linewidth', 1.3);
    plot(a3, 100*P(:,3,q), sty{q}, 'color', [0.1 0.4 0.8], 'linewidth', 1.3);
end
grid on; xlabel('A3 offset (dB)'); ylabel('ping-pong rate (%)'); title('Ping-pong shrinks with the A3 offset');
savefig(fh, outdir, 'E5_a3_tradeoff');
end

% =====================================================================================
function exp_E6(outdir, quick)
cfg = default_config();  cfg.ue_spread_km = 2; cfg.t_sim = 25; cfg.n_ho_target = 2; cfg.n_runs = 3;
Ns = [20 50 100 200 400];
if quick, Ns = [20 100]; cfg.n_runs = 2; end
S0 = make_schemes(3);  S2 = make_schemes(3, 2);
S = [S0(2), S0(4), S2(4)];  S(3).name = 'CHO location K=3, 2 km jitter';
pk = zeros(numel(Ns), 3); rf = pk; dl = pk;
for i = 1:numel(Ns)
    c = cfg; c.n_ue = Ns(i);  R = run_population(c, S);
    pk(i,:) = R.mean(:, strcmp(R.kpi,'peak_load'))'; rf(i,:) = R.mean(:, strcmp(R.kpi,'rach_fail_pct'))';
    dl(i,:) = R.mean(:, strcmp(R.kpi,'rach_delay_ms'))';
end
say(outdir, '\n=== E6: UEs clustered within 2 km (earth-moving cells) ===\n');
say(outdir, 'N UEs:                    %s\n', mat2str(Ns));
for s = 1:3
    say(outdir, '%-30s peak msgs/100ms %s | RACH fail %% %s | access delay ms %s\n', S(s).name, ...
        mat2str(round(pk(:,s)')), mat2str(round(10*rf(:,s)')/10), mat2str(round(dl(:,s)')));
end
fh = figure('visible','off','position',[100 100 1000 330]);
subplot(1,3,1); plot(Ns, pk, '-o', 'linewidth', 1.4); grid on; xlabel('UEs in hot-spot'); title('Peak messages per 100 ms');
legend({S.name}, 'location', 'northwest');
subplot(1,3,2); plot(Ns, rf, '-o', 'linewidth', 1.4); grid on; xlabel('UEs in hot-spot'); title('Random-access failure (%)');
subplot(1,3,3); plot(Ns, dl, '-o', 'linewidth', 1.4); grid on; xlabel('UEs in hot-spot'); title('Mean access delay (ms)');
savefig(fh, outdir, 'E6_storm_moving');
end

% =====================================================================================
function exp_E7(outdir, quick)
cfg = default_config();  nrun = 30;  if quick, nrun = 4; end
Ns = [20 50 100 200 400 800];  if quick, Ns = [20 200]; end
sch = {struct('type','baseline'), ...
       struct('type','group','G',10,'W',0,'order','random'), ...
       struct('type','group','G',10,'W',2,'order','random')};
nm = {'baseline (all at once)','group HO, no stagger','group HO, 2 s stagger'};
pk = zeros(numel(Ns), 3); rf = pk; it = pk; mu = pk;
for i = 1:numel(Ns)
    for s = 1:3
        a = zeros(1,4);
        for r = 1:nrun
            set_seed(100*r + s);  o = sim_fixed_group(cfg, Ns(i), sch{s});
            a = a + [o.peak_load o.rach_fail_pct o.intr_ms o.msgs_per_ue];
        end
        a = a/nrun;  pk(i,s) = a(1); rf(i,s) = a(2); it(i,s) = a(3); mu(i,s) = a(4);
    end
end
say(outdir, '\n=== E7: quasi-earth-fixed cell, all UEs must leave at once (%d seeds) ===\n', nrun);
say(outdir, 'N UEs:                    %s\n', mat2str(Ns));
for s = 1:3
    say(outdir, '%-24s peak msgs/100ms %s | RACH fail %% %s | interruption ms %s\n', nm{s}, ...
        mat2str(round(pk(:,s)')), mat2str(round(10*rf(:,s)')/10), mat2str(round(it(:,s)')));
end
i100 = min(3, numel(Ns));
say(outdir, 'messages per UE at N=%d: baseline %.1f, group %.1f (assumed group signalling model)\n', Ns(i100), mu(i100,1), mu(i100,2));
% stagger window and ordering at N = 400
Ws = [0 0.25 0.5 1 2 4];  N0 = 400;  ords = {'random','location','payload'};
pkw = zeros(numel(Ws), 1); rfw = pkw; itw = pkw; leadw = pkw; wi = zeros(3,1);
for j = 1:numel(Ws)
    a = zeros(1,4);
    for r = 1:nrun
        set_seed(500*r + j);  o = sim_fixed_group(cfg, N0, struct('type','group','G',10,'W',Ws(j),'order','random'));
        a = a + [o.peak_load o.rach_fail_pct o.intr_ms o.lead_s];
    end
    a = a/nrun;  pkw(j) = a(1); rfw(j) = a(2); itw(j) = a(3); leadw(j) = a(4);
end
for q = 1:3
    for r = 1:nrun
        set_seed(900*r + q);  o = sim_fixed_group(cfg, N0, struct('type','group','G',10,'W',2,'order',ords{q}));
        wi(q) = wi(q) + o.intr_w_ms/nrun;
    end
end
say(outdir, 'N=%d, stagger window W (s) %s\n  peak msgs/100ms %s | RACH fail %% %s | interruption ms %s | mean early execution (s) %s\n', ...
    N0, mat2str(Ws), mat2str(round(pkw')), mat2str(round(10*rfw')/10), mat2str(round(itw')), mat2str(round(100*leadw')/100));
say(outdir, 'payload-weighted interruption (ms) for W=2 s: random %.1f | location-sorted %.1f | payload-sorted %.1f\n', wi(1), wi(2), wi(3));
fh = figure('visible','off','position',[100 100 1000 330]);
subplot(1,3,1); plot(Ns, pk, '-o', 'linewidth', 1.4); grid on; xlabel('UEs in cell'); title('Peak messages per 100 ms'); legend(nm, 'location', 'northwest');
subplot(1,3,2); plot(Ns, rf, '-o', 'linewidth', 1.4); grid on; xlabel('UEs in cell'); title('Random-access failure (%)');
subplot(1,3,3); plot(Ws, itw, '-o', 'linewidth', 1.4); grid on; xlabel('stagger window W (s), N = 400'); title('Mean service interruption (ms)');
savefig(fh, outdir, 'E7_group_ho');
end

% ===================================== helpers ======================================
function setup_graphics()
try
    if exist('OCTAVE_VERSION', 'builtin'), graphics_toolkit('gnuplot'); end
catch
end
set(0, 'defaultfigurevisible', 'off');
end

function savefig(fh, outdir, name)
print(fh, fullfile(outdir, [name '.png']), '-dpng', '-r110');
close(fh);
end

function say(outdir, fmt, varargin)
s = sprintf(fmt, varargin{:});
fprintf('%s', s);
fid = fopen(fullfile(outdir, 'summary.txt'), 'a');
fprintf(fid, '%s', s);  fclose(fid);
end

function print_table(outdir, R)
say(outdir, '%-24s %7s %7s %8s %7s %7s %8s %8s\n', 'scheme', 'fail', 'pp', 'msg/HO', 'Uu/HO', 'Xn/HO', 'outage%', 'peak');
k = @(n) find(strcmp(R.kpi, n));
for s = 1:numel(R.names)
    m = R.mean(s,:);
    say(outdir, '%-24s %7.3f %7.3f %8.2f %7.2f %7.2f %8.2f %8.1f\n', R.names{s}, m(k('fail_rate')), m(k('pp_rate')), ...
        m(k('msgs_per_ho')), m(k('uu_per_ho')), m(k('xn_per_ho')), m(k('outage_pct')), m(k('peak_load')));
end
end

function write_csv(fname, R)
fid = fopen(fname, 'w');
fprintf(fid, 'scheme');  for j = 1:numel(R.kpi), fprintf(fid, ',%s,%s_ci95', R.kpi{j}, R.kpi{j}); end
fprintf(fid, '\n');
for s = 1:numel(R.names)
    fprintf(fid, '"%s"', R.names{s});
    for j = 1:numel(R.kpi), fprintf(fid, ',%.5g,%.3g', R.mean(s,j), R.ci(s,j)); end
    fprintf(fid, '\n');
end
fclose(fid);
end
