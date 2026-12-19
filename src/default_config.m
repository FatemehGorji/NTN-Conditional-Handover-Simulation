function cfg = default_config()
%DEFAULT_CONFIG  Every model parameter in one place.
%   Values marked [paper] come from Table I of Saglam, WINCOM 2023 (LEO-600 column).
%   Values marked [assumed] are modelling choices NOT given in the paper; they are
%   exposed so you can sweep them (see run_all.m, experiments E3-E5).

% ---- satellite / beam geometry ------------------------------------------------
cfg.h_km         = 600;     % [paper] altitude
cfg.v_kms        = 7.56;    % [paper] satellite speed, used as beam ground speed
cfg.beam_diam_km = 50;      % [paper] beam diameter
cfg.R_km         = cfg.beam_diam_km/2;
cfg.spacing_km   = 40;      % [assumed] along-track cell spacing (10 km overlap)
cfg.n_cells      = 15;      % [assumed] length of the cell chain along the track
cfg.x_start_km   = 30;      % [assumed] along-track position of cell 1 at t = 0

% ---- radio / link budget -------------------------------------------------------
cfg.fc_hz        = 2e9;     % [paper] S-band
cfg.eirp_dbw_mhz = 34;      % [paper] EIRP density at beam centre
cfg.ant_radius_m = 1.0;     % [paper] 2 m aperture diameter -> 1 m radius
cfg.scs_khz      = 15;      % [assumed] RSRP is per resource element
cfg.sigma_sf_db  = 3;       % [assumed] shadow-fading std (paper only lists a 3 dB margin)
cfg.sf_tcorr_s   = 1.0;     % [assumed] shadow-fading correlation time
cfg.l3_alpha     = 0.25;    % [assumed] layer-3 filter coefficient per step
cfg.r_out_km     = 28;      % [assumed] radius where the link is declared out of sync...
cfg.q_margin_db  = 3;       % [assumed] ...minus this shadowing margin (paper: 3 dB)

% ---- time base -----------------------------------------------------------------
cfg.dt           = 0.1;     % [assumed] simulation step (s)
cfg.t_sim        = 80;      % [assumed] max duration per UE (s)
cfg.n_ho_target  = 12;      % stop a UE after this many successful HOs (12 = lcm(1..4))

% ---- RSRP-based triggers (baseline HO / baseline CHO) ---------------------------
cfg.a3_offset_db = 2;       % [assumed] A3 offset incl. hysteresis
cfg.ttt_s        = 0.32;    % [assumed] time-to-trigger
cfg.cho_prep_offset_db = 3; % [assumed] CHO preparation: neighbour > serving - offset
cfg.t_ho_prep    = 0.2;     % [assumed] MR -> HO command latency of a legacy/reactive HO (s)
cfg.t_rlf        = 0.5;     % [assumed] out-of-sync time before radio link failure (s)
cfg.t_reest      = 1.0;     % [assumed] RRC re-establishment time after RLF (s)
cfg.t_pp         = 2.0;     % [assumed] ping-pong window (s)
cfg.t_valid      = 30;      % [assumed] lifetime of a stored CHO configuration (s)

% ---- proposed location / time triggers ------------------------------------------
cfg.L1_km        = 22;      % source-centre distance must be >= L1   (1st location trigger)
cfg.L2_km        = 23;      % target-centre distance must be <= L2   (2nd location trigger)
cfg.loc_prep_km  = 15;      % preparation starts when source distance >= this
cfg.time_prep_lead_s   = 2.0; % time trigger: prepare when remaining service time <= this
cfg.time_exec_margin_s = 0.5; % time trigger: execute when remaining service time <= this
cfg.sigma_gnss_km = 0.01;   % [assumed] UE GNSS error (10 m)
cfg.sigma_eph_km  = 0.5;    % [assumed] satellite ephemeris error (along-track bias)

% ---- UE population ----------------------------------------------------------------
cfg.n_ue         = 30;
cfg.n_runs       = 10;      % Monte-Carlo runs
cfg.ue_x0_km     = 0;       % centre of the along-track UE distribution
cfg.ue_spread_km = 40;      % along-track spread of UEs (small value = hot-spot)
cfg.y_max_km     = 12;      % cross-track spread of UEs (+/-)
cfg.seed         = 1;
cfg.load_bin_s   = 0.1;     % bin width for the signalling-load time series

% ---- random access (PRACH) -----------------------------------------------------
cfg.rach_preambles = 54;    % contention-based preambles per occasion
cfg.rach_period_s  = 0.02;  % one RACH occasion every 20 ms
cfg.rach_backoff_ro= 5;     % uniform back-off in occasions after a collision
cfg.rach_max_att   = 10;    % preambleTransMax
cfg.rach_proc_s    = 0.05;  % RAR + Msg3/4 incl. NTN round trip

% ---- quasi-earth-fixed cell / group handover experiment -------------------------
cfg.fx_dwell_s     = 30;    % [assumed] time at which the old cell stops serving
cfg.fx_prep_lead_s = 3;     % [assumed] preparation happens this long before the end
cfg.fx_margin_s    = 0.3;   % [assumed] last execution happens this long before the end
cfg.fx_complete_spread_s = 1; % [assumed] UEs answer the group reconfiguration within this window

cfg = finalize_config(cfg);
end
