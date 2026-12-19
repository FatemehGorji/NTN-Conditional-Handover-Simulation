function g = beam_gain_db(cfg, r_km, lambda)
%BEAM_GAIN_DB  Gain relative to boresight (dB) of a circular-aperture antenna.
%   G(theta)/Gmax = (2 J1(u)/u)^2 with u = 2*pi*a/lambda*sin(theta)
%   where theta is the off-nadir angle of a ground point at distance r_km.
if nargin < 3, lambda = 3e8/cfg.fc_hz; end
theta = atan(r_km ./ cfg.h_km);
u = 2*pi*cfg.ant_radius_m/lambda .* sin(theta);
lin = ones(size(u));
nz = abs(u) > 1e-9;
lin(nz) = (2*besselj(1, u(nz)) ./ u(nz)).^2;
g = 10*log10(max(lin, 1e-4));       % floor at -40 dB (side-lobe region)
end
