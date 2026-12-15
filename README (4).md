# NTN-Conditional-Handover-Simulation

A MATLAB-based partial reimplementation of the research paper *Conditional Handover for Non-Terrestrial Networks* (IEEE WINCOM 2023).

## Objective

Investigate signaling overhead reduction through multi-tier Conditional Handover (CHO) in LEO satellite networks. The purpose of handover (HO) is to maintain the UE's connection to the network and minimize service interruptions.

## Implementation — V1.0

- Single stationary UE (User Equipment).
- LEO satellite scenario at 600 km altitude.
- Four consecutive cells with a predefined handover sequence.
- Simplified baseline and multi-tier CHO signaling models.
- Signaling event counting, performance comparison and visualization.

In CHO, the UE stores a target-cell configuration and executes the handover when the configured execution condition is satisfied. The proposed approach in the reference paper also considers configurations for successive future cells. V1.0 represents this concept using stored cell identifiers and assumes successful handovers; it does not simulate execution conditions dynamically.

## Mathematical Model and Methodology

### 1. Cell Crossing Time

The approximate cell crossing time is calculated as:

```math
T_{\text{cross}} = \frac{D_{\text{beam}}}{v_{\text{beam}}}
```

Where:

- `D_beam`: Beam diameter (50 km).
- `v_beam`: Assumed beam movement speed (7.56 km/s).

```math
T_{\text{cross}} = \frac{50}{7.56} \approx 6.61\ \text{s}
```

### 2. Number of Handovers

For a predefined sequence of consecutive cells visited once:

```math
N_{\text{HO}} = N_{\text{cells}} - 1
```

For four cells:

```math
N_{\text{HO}} = 4 - 1 = 3
```

### 3. Handover Execution Time

The assumed handover times are:

```math
t_i = i \times T_{\text{cross}}
```

Here, `i` is the handover index, starting at 1. These times are predefined estimates, not dynamically detected handover events.

### 4. Baseline CHO Signaling

The baseline model counts seven signaling events for each handover.

```math
S_{\text{baseline}} = N_{\text{HO}} \times N_{\text{messages}}
```

```math
S_{\text{baseline}} = 3 \times 7 = 21
```

### 5. Proposed Multi-tier CHO Signaling

The proposed model assumes one preparation batch and shared configuration delivery for three successive target cells.

```math
S_{\text{proposed}} = S_{\text{shared}} + S_{\text{target}} + S_{\text{execution}}
```

- `S_shared`: Shared preparation events (one Measurement Report, one RRC Reconfiguration and one RRC Reconfiguration Complete).
- `S_target`: Target preparation events (one Handover Request and one ACK for each target).
- `S_execution`: Execution and completion events (one abstract synchronization event and one Handover Success per handover).

```math
S_{\text{shared}} = 3
```

```math
S_{\text{target}} = 2N_{\text{HO}}
```

```math
S_{\text{execution}} = 2N_{\text{HO}}
```

Therefore, for one preparation batch:

```math
S_{\text{proposed}} = 3 + 4N_{\text{HO}}
```

```math
S_{\text{proposed}} = 3 + 4(3) = 15
```

### 6. Signaling Overhead Reduction

The percentage reduction in counted events relative to the simplified baseline is:

```math
R = \frac{S_{\text{baseline}} - S_{\text{proposed}}}{S_{\text{baseline}}} \times 100\%
```

```math
R = \frac{21 - 15}{21} \times 100\% \approx 28.57\%
```

### 7. Comparison with the Reference Paper

```math
\Delta R = R_{\text{paper}} - R_{\text{model}}
```

```math
\Delta R \approx 33.34 - 28.57 = 4.77
```

The numerical difference is approximately 4.77 percentage points when the reductions are expressed in percent. This is a descriptive comparison, not a validation error, because the two models use different assumptions and the paper does not disclose its full signaling accounting methodology.

## Preliminary Results

| Parameter | Baseline CHO | Proposed CHO |
|---|---:|---:|
| Total handovers | 3 | 3 |
| Preparation events | 15 | 9 |
| Execution and completion events | 6 | 6 |
| Total signaling events | 21 | 15 |
| Signaling reduction | — | 28.57% |

Table II of the original paper reports a signaling overhead reduction of 33.34% for the 600 km LEO scenario. The V1.0 result follows from the simplified event-counting assumptions and is not a reproduction of that result.

## Model Assumptions and Limitations

- Constant beam footprint speed approximated by satellite orbital speed; full-diameter crossing assumed.
- One stationary UE and a predefined cell sequence (A → B → C → D).
- All target preparations and handovers succeed; stored configurations remain valid.
- Shared reporting and configuration delivery are assumed without additional updates.
- Synchronization is counted as one abstract event, not one standardized message; not all protocol messages are modeled.
- Signaling is measured by event counts, not bytes, radio resource consumption or transmission time.
- Dynamic orbital geometry, RSRP/RSRQ, conditional execution triggers, group handover and handover failures are not yet modeled.

The satellite parameters are based on Table I of the paper. The event-counting equations are derived from the assumptions of V1.0 and are not directly provided by the original paper.

## How to Run

Open `NTN_CHO_Simulation.m` in MATLAB and run the script. It prints the signaling counts and generates two comparison plots.

## Reference

Mehmet Izzet Saglam, "Conditional Handover for Non-Terrestrial Networks," IEEE WINCOM, 2023.

DOI: [10.1109/WINCOM59760.2023.10322919](https://doi.org/10.1109/WINCOM59760.2023.10322919)
