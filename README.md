# NTN conditional handover: a simulation study

A MATLAB/Octave study of the ideas in *Conditional Handover for Non-Terrestrial Networks*
(Saglam, IEEE WINCOM 2023): multi-tier conditional handover (CHO) with location- and
time-based execution triggers, and group handover to avoid signalling storms in LEO networks.

This is **not** a reproduction of the paper's numbers. The paper does not publish its
channel model, trigger parameters or message accounting, so nothing here can be tuned to match
Table II honestly. What this repository does is rebuild the mechanisms, make every assumption
explicit, and test which of the paper's claims survive when you vary those assumptions.

The first three versions (single UE, event counting) are kept in `legacy/`.

## What is modelled

| | legacy V1-V3 | this version |
|---|---|---|
| UEs | 1, on the ground track | many, random along- and cross-track position, Monte-Carlo with 95 % CIs |
| Radio | none | link budget from paper Table I, Bessel beam pattern, correlated shadow fading, L3 filter |
| Baselines | single-candidate CHO only | legacy HO and RSRP-triggered CHO (A3 + time-to-trigger) |
| Proposed | location trigger, 3 tiers | location trigger, time trigger, K tiers, config lifetime, GNSS/ephemeris error |
| Failures | assumed none | out-of-sync timer, radio link failure, lost HO commands, re-establishment |
| Ping-pong | not modelled | counted |
| Signalling | 7 abstract events per HO | message flow of Fig. 1 (TS 38.300), split into air interface and Xn |
| Storm | not modelled | RACH contention, hot-spots, group handover with staggered execution |

Equations and definitions are in [`docs/MODEL.md`](docs/MODEL.md). Every parameter that the paper
does not give is tagged `[assumed]` in `src/default_config.m`.

## Running it

```matlab
addpath('tests'); run_tests      % 12 sanity checks, a few seconds
run_all                          % all experiments, about 6 min in Octave
run_all('E3')                    % one experiment
run_all('all', 1)                % quick smoke test
```

Results go to `results/` (figures, `summary.txt`, `E1_kpis.csv`). Everything is seeded.
Developed and tested with GNU Octave 8.4. It uses only base MATLAB functions but I have
not run it in MATLAB itself.

## Results

All numbers below are from `results/summary.txt` (10 runs x 30 UEs, 95 % CIs in the CSV).

### E1: five schemes on the same UEs and channels

| scheme | HO failure | ping-pong | messages / successful HO |
|---|---:|---:|---:|
| Legacy HO (RSRP) | 60.2 % | 1.5 % | 13.4 |
| CHO baseline (RSRP) | 32.5 % | 1.2 % | 13.6 |
| CHO location, K=1 | 4.5 % | 0 | 9.3 |
| CHO location, K=3 | 4.5 % | 0 | 7.5 |
| CHO time, K=3 | 4.2 % | 0 | 7.5 |

![E1](results/E1_comparison.png)

Compared with the paper's Table II (LEO-600: HO failure 70.66 % / 0 % / 0 %, ping-pong 0 / 46.39 % /
2.47 %, signalling reduction 33.34 %):

* The **ordering** agrees: RSRP triggers are poor in NTN, location/time triggers are much better.
* The **magnitudes** do not. My CHO baseline fails 32 % of the time (paper: 0 %) and ping-pongs 1.2 %
  (paper: 46 %). E5 shows why: both numbers move a lot with the A3 offset and the fading
  level, which the paper does not report. With A3 = 0 dB and sigma = 5 dB the baseline CHO ping-pongs
  25 % of the time; with A3 = 2 dB it fails instead. RSRP triggers trade one problem for the other.
* The proposed scheme's 0 % failure is **not** reproduced either: 4.5 % of handovers still fail because
  shadow fading alone can push the serving link out of sync (see E5, sigma = 5 dB: 33 %).
  Location and time triggers cannot see fading.

### Signalling reduction depends on what you count

* Noise-free, message flow of Fig. 1: legacy HO costs 7 messages, single-candidate CHO costs 9,
  and K=3 CHO costs 7 (E2). Tiers only win back what CHO added; against **legacy HO** there is
  no saving.
* Monte-Carlo, same triggers, K=3 vs K=1: **19.3 %** fewer messages per HO (+/- 0.6).
* Monte-Carlo, K=3 vs the RSRP CHO baseline: 44.7 %. This overstates the benefit of tiers, because the
  baseline also pays for failures and re-establishments. The paper's 33.34 % lies between the
  clean tier effect and this figure, and it cannot be pinned down without its accounting.

![E2](results/E2_deterministic.png)

### E3: tiers have a price the paper does not quantify

![E3](results/E3_tiers.png)

| K | 1 | 2 | 3 | 4 |
|---|---:|---:|---:|---:|
| messages/HO, config lifetime 20 s | 9.30 | 7.92 | 7.56 | 7.35 |
| messages/HO, config lifetime 10 s | 9.30 | 7.92 | 9.37 | 10.7 |
| reserved target-config seconds per HO (20 s) | 0.6 | 3.2 | 5.9 | 8.5 |

Going from K=1 to K=4 saves about 21 % of messages but keeps 14x more target-cell resources reserved.
If configurations expire after 10 s (ephemeris ageing, resource timers), K=3 is *worse* than K=2:
stale configurations are cancelled and re-prepared. The right K depends on the validity time.

### E4/E5: where the triggers break

![E4](results/E4_crosstrack.png)
![E5](results/E5_a3_tradeoff.png)

* Off the ground track, UEs have less link margin and everything gets worse; the time trigger degrades more
  gracefully (11 % failures at 20 km cross-track) than fixed distance thresholds (15 %).
* Under strong fading (5 dB) the location trigger fails 33 % of the time, about as often as an RSRP CHO
  with a 0 dB offset. A realistic design probably needs location *and* an RSRP guard.

### E6/E7: signalling storms

![E6](results/E6_storm_moving.png)
![E7](results/E7_group_ho.png)

* **Earth-moving cells, UEs clustered in 2 km** (E6): location triggers *synchronise* the UEs, so the peak
  load is 29-67 % higher than for noisy RSRP triggers (828 vs 600 messages per 100 ms at 400 UEs).
  Spreading the trigger point by 2 km helps by only 8 %. The 54 preambles per 20 ms are not exhausted up to 400 UEs;
  access delay grows from 56 to about 117 ms.
* **Quasi-earth-fixed cells** (E7): group handover without staggering is *worse* than the baseline
  (peak 2346 vs 1525 messages per 100 ms at 400 UEs). With a 2 s stagger window it is about 10x lower (160)
  and removes the 71 % random-access failure seen at 800 UEs. Service interruption drops from
  about 630 ms to 64 ms, but most of that comes from the time trigger anticipating the end of the cell, not from grouping.
  Ordering the UEs by location or payload makes no difference in this model (63.4 / 64.2 / 63.4 ms).

## Limitations

* One-dimensional beam motion with a flat-earth distance model; no orbit propagation, no satellite-to-satellite
  change, no elevation-dependent channel. Stationary UEs only.
* Shadow-fading level and correlation time, A3/TTT values, RLF timers and the baseline behaviour in the
  earth-fixed case are assumptions. The results for failure and ping-pong are only as good as those.
* Message sizes are rough assumptions and only feed the secondary kilobyte metric.
* RACH outcomes do not feed back into the mobility state (a failed access does not delay the next handover).
  RACH-less handover (Rel-17) is not modelled.
* Group-handover signalling (batched Xn messages, group-cast reconfiguration, no measurement report) is my interpretation
  of one paragraph of the paper.
* The simulator is deliberately simple: it explores mechanisms and sensitivities, it is not an
  system-level calibrated 3GPP simulator.

## Layout

```
run_all.m            experiments E1-E7, figures, summary
src/                 default_config, make_ue_context, sim_ue (state machine), run_population,
                     sim_fixed_group, rach_access, rsrp_det_dbm, msg_def, ...
tests/run_tests.m    sanity checks
docs/MODEL.md        equations and definitions
results/             figures, summary.txt, E1_kpis.csv
legacy/              the original V1-V3 scripts and README
AI_USE.md            note on tool use (edit before publishing)
```

## Reference

M. I. Saglam, "Conditional Handover for Non-Terrestrial Networks," 2023 10th International Conference on
Wireless Networks and Mobile Communications (WINCOM), doi:10.1109/WINCOM59760.2023.10322919.
