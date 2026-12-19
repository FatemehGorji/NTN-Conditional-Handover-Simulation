function p = rsrp_det_dbm(cfg, r_km)
%RSRP_DET_DBM  Deterministic RSRP (dBm per resource element) vs ground distance r_km
%   from the beam centre. Free-space loss at the slant range + the Bessel
%   (circular-aperture) beam pattern of 3GPP TR 38.811 sec. 6.4.1.
%   No shadowing here; shadowing is added per UE in make_ue_context.
lambda  = 3e8 / cfg.fc_hz;
slant   = sqrt(cfg.h_km^2 + r_km.^2);                       % km, flat-earth approximation
fspl    = 32.45 + 20*log10(slant) + 20*log10(cfg.fc_hz/1e6); % dB
p_re    = cfg.eirp_dbw_mhz + 10*log10(cfg.scs_khz/1000) + 30; % dBm per RE at beam centre
p = p_re + beam_gain_db(cfg, r_km, lambda) - fspl;
end
