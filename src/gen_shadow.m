function s = gen_shadow(nT, C, sigma_db, tcorr_s, dt)
%GEN_SHADOW  Time-correlated log-normal shadowing, AR(1), independent per cell.
if sigma_db <= 0
    s = zeros(nT, C);
    return;
end
rho = exp(-dt/tcorr_s);
s0  = sigma_db*randn(1, C);
w   = randn(nT, C);
s   = filter(sqrt(1-rho^2)*sigma_db, [1 -rho], w, rho*s0);
end
