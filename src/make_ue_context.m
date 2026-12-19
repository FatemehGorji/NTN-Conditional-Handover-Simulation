function ctx = make_ue_context(cfg, xu, y)
%MAKE_UE_CONTEXT  Everything about one stationary UE that does not depend on the scheme.
%   Random draws (shadowing, GNSS and ephemeris errors) are made once per UE so that
%   all schemes are compared on identical channel realisations (paired comparison).
%   xu, y: along-track and cross-track ground position of the UE (km).
nT = floor(cfg.t_sim/cfg.dt) + 1;
C  = cfg.n_cells;
t  = (0:nT-1)' * cfg.dt;
xc0 = cfg.x_start_km - (0:C-1)*cfg.spacing_km;               % 1 x C cell-centre positions at t=0
X  = repmat(xc0, nT, 1) + cfg.v_kms*repmat(t, 1, C);          % moving beam centres
D  = sqrt((xu - X).^2 + y^2);                                 % true UE-to-centre distance
sh = gen_shadow(nT, C, cfg.sigma_sf_db, cfg.sf_tcorr_s, cfg.dt);
raw = rsrp_det_dbm(cfg, D) + sh;                              % L1 RSRP incl. shadowing
a  = cfg.l3_alpha;
F  = filter(a, [1 -(1-a)], raw, (1-a)*raw(1,:));              % L3-filtered RSRP

e_pos = cfg.sigma_gnss_km * randn(1,2);                       % what the UE believes
e_eph = cfg.sigma_eph_km  * randn;                            % what SIB19 ephemeris implies
Xp = X + e_eph;
Dp = sqrt((xu + e_pos(1) - Xp).^2 + (y + e_pos(2))^2);

ctx.t = t; ctx.X = X; ctx.Xp = Xp; ctx.D = D; ctx.Dp = Dp;
ctx.raw = raw; ctx.F = F;
ctx.xu = xu; ctx.y = y;
ctx.xu_p = xu + e_pos(1); ctx.y_p = y + e_pos(2);
ctx.u_jit = rand;                                             % per-UE random number for jittered triggers
end
