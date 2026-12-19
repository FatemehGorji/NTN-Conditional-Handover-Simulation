function cfg = finalize_config(cfg)
%FINALIZE_CONFIG  Recompute derived fields. Call after changing any radio parameter.
cfg.R_km = cfg.beam_diam_km/2;
cfg.Qout_dbm = rsrp_det_dbm(cfg, cfg.r_out_km) - cfg.q_margin_db;
end
