function run_tests()
%RUN_TESTS  Sanity checks. Run from the repository root:  run_tests
here = fileparts(mfilename('fullpath'));
addpath(fullfile(here, '..', 'src'));
cfg = default_config();
nfail = 0;

% 1. beam pattern: 0 dB at boresight, roughly -3..-4 dB at the beam edge (paper: 50 km beam)
g0 = beam_gain_db(cfg, 0);  ge = beam_gain_db(cfg, cfg.R_km);
nfail = nfail + check('beam gain at centre is 0 dB', abs(g0) < 1e-9);
nfail = nfail + check('beam gain at edge is between -4.5 and -2.5 dB', ge < -2.5 && ge > -4.5);
fprintf('   edge gain = %.2f dB, centre RSRP = %.1f dBm, Qout = %.1f dBm\n', ge, rsrp_det_dbm(cfg,0), cfg.Qout_dbm);

% 2. deterministic scenario: no noise, UE on the ground track
d = cfg; d.sigma_sf_db = 0; d.sigma_gnss_km = 0; d.sigma_eph_km = 0; d = finalize_config(d);
ctx = make_ue_context(d, 0, 0);
S = make_schemes(3);
o1 = sim_ue(d, S(3), ctx);      % location, K=1
o3 = sim_ue(d, S(4), ctx);      % location, K=3
oh = sim_ue(d, S(1), ctx);      % legacy HO
nfail = nfail + check('K=1: 12 handovers, no failure, no ping-pong, no reactive HO', ...
    o1.n_ok == 12 && o1.n_fail == 0 && o1.n_pp == 0 && o1.n_react == 0);
nfail = nfail + check('K=3: 12 handovers, no failure, no ping-pong, no reactive HO', ...
    o3.n_ok == 12 && o3.n_fail == 0 && o3.n_pp == 0 && o3.n_react == 0);
m1 = sum(o1.ev(:,3)) / o1.n_ok;  m3 = sum(o3.ev(:,3)) / o3.n_ok;
nfail = nfail + check('CHO K=1 costs exactly 9 messages per HO', abs(m1 - 9) < 1e-9);
nfail = nfail + check('CHO K=3 costs exactly 7 messages per HO', abs(m3 - 7) < 1e-9);
nfail = nfail + check('inter-HO time equals spacing/speed (5.29 s) within one step', ...
    all(abs(diff(o1.exec_t) - d.spacing_km/d.v_kms) <= d.dt + 1e-9));
fprintf('   legacy HO deterministic: %d ok, %d failed, %.1f messages/HO\n', ...
    oh.n_ok, oh.n_fail, sum(oh.ev(:,3))/max(oh.n_ok,1));

% 3. same input -> same output (reproducibility)
set_seed(5); c1 = make_ue_context(cfg, 3, 4);
set_seed(5); c2 = make_ue_context(cfg, 3, 4);
nfail = nfail + check('seeded runs are reproducible', isequal(c1.raw, c2.raw));

% 4. RACH: few UEs succeed, a huge burst fails
set_seed(2);
r1 = rach_access(cfg, 1.0*ones(10,1));
r2 = rach_access(cfg, 1.0*ones(3000,1));
nfail = nfail + check('RACH: 10 simultaneous UEs all succeed', all(r1.ok));
nfail = nfail + check('RACH: 3000 simultaneous UEs cause failures', mean(~r2.ok) > 0.2);
fprintf('   RACH 3000 UEs: %.0f %% fail\n', 100*mean(~r2.ok));

% 5. KPIs are valid fractions
q = cfg; q.n_runs = 2; q.n_ue = 8;
R = run_population(q, S);
k = find(strcmp(R.kpi,'fail_rate')); p = find(strcmp(R.kpi,'pp_rate'));
nfail = nfail + check('failure and ping-pong rates lie in [0,1]', ...
    all(R.mean(:,k) >= 0 & R.mean(:,k) <= 1) && all(R.mean(:,p) >= 0 & R.mean(:,p) <= 1));

if nfail == 0, fprintf('\nALL TESTS PASSED\n'); else, fprintf('\n%d TEST(S) FAILED\n', nfail); end
end

function f = check(name, cond)
if cond, fprintf('[ ok ] %s\n', name); f = 0; else, fprintf('[FAIL] %s\n', name); f = 1; end
end
