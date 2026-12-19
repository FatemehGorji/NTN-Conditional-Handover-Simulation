# Model description

## Geometry
Cells are beam footprints moving along a straight ground track at v = 7.56 km/s (the paper uses the
orbital speed as beam speed; the true ground-track speed at 600 km is about 6.9 km/s). Cell *j* has its
centre at x_j(t) = x_start - (j-1) d + v t, with spacing d = 40 km and radius R = 25 km (10 km overlap).
A stationary UE at (x_u, y) has ground distance d_j(t) = sqrt((x_u - x_j(t))^2 + y^2) to cell *j*.
Because cells move in +x, cell j+1 is the next one to cover the UE.

## Radio
RSRP_j(t) = P_RE + G(d_j) - FSPL(slant_j) + S_j(t), in dBm per resource element.

* P_RE = EIRP density (34 dBW/MHz) + 10 log10(15 kHz / 1 MHz) + 30. At beam centre this gives -108.3 dBm.
* G: circular-aperture pattern, G = (2 J1(u)/u)^2, u = (2 pi a / lambda) sin(theta), theta = atan(d/h),
  a = 1 m, f = 2 GHz. This gives -3.5 dB at the 25 km beam edge, consistent with a 50 km "3 dB beam".
* FSPL at slant range sqrt(h^2 + d^2).
* S_j: AR(1) shadow fading, sigma = 3 dB, correlation time 1 s, independent per cell and UE.
* L3 filter: F(n) = (1-a) F(n-1) + a RSRP(n), a = 0.25.
* Out of sync when RSRP < Q_out = RSRP(28 km) - 3 dB.

## Schemes
* **Legacy HO**: A3 event (best neighbour > serving + offset for TTT), Measurement Report, command after 0.2 s,
  delivered only if the serving link is above Q_out.
* **CHO baseline (RSRP)**: prepares the best neighbour when it is within 3 dB of the serving cell; executes on
  A3 + TTT without needing the serving link; unused candidates are cancelled. If the A3 target was not prepared the
  UE falls back to a reactive HO.
* **CHO location**: prepares when the source distance >= 15 km and the source has passed the UE; executes when
  source distance >= L1 (22 km) and target distance <= L2 (23 km). UE uses GNSS position and SIB19
  ephemeris, both with error.
* **CHO time**: same but triggered by the remaining service time of the source cell,
  T_left = (x_u - x_s + sqrt(R^2 - y^2)) / v, executing at T_left <= 0.5 s.
* **K tiers**: when the next cell has no valid configuration, the next K cells are prepared in one batch.
  Configurations expire after `t_valid` seconds.

## Message accounting (Fig. 1 of the paper, TS 38.300)
| phase | messages |
|---|---|
| CHO preparation batch | 1 MR, K x (HO request + ack), 1 RRC reconfiguration, 1 reconfiguration complete |
| CHO execution | early status transfer, sync/access, HO success, SN status transfer |
| legacy / reactive HO | MR, HO request, ack, RRC reconfiguration, sync/access, HO success, SN status transfer |
| baseline CHO extra | one HO cancel per unused candidate |
| failure | re-establishment (3 Uu) + context fetch (1 Xn); extra RACH attempts counted individually |

Noise-free this gives 7 messages/HO (legacy), 9 (CHO, K=1) and 7 (CHO, K=3, 12 HOs).

## KPIs
* HO failure rate = (RLFs + lost commands + failed random access) / (successful HOs + RLFs).
* Ping-pong = return to the previous cell within 2 s, divided by successful HOs.
* Messages per HO = all messages (including re-establishment and RACH retries) / successful HOs.
* Reserved configuration-seconds = integral of the number of stored configurations over time.
* Peak load = most messages in any 100 ms bin across the population.

## Random access
Contention-based: 54 preambles every 20 ms; losers back off 1-5 occasions; up to 10 attempts; 50 ms for RAR and
Msg3/4. All execution requests of one population compete for the same occasions.

## Group handover (E7)
Baseline: per-UE preparation; execution detected only after the old cell stops (TTT + up to 0.1 s).
Group: one batched request/ack per group of 10, one group-cast reconfiguration, one complete per UE (spread over
1 s), no MR; execution times are spread over a window W before the cell ends. These are my assumptions.
