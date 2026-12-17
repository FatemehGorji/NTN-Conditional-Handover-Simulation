# NTN Conditional Handover Simulation

A MATLAB-based reimplementation of the research paper *Conditional Handover for Non-Terrestrial Networks* (IEEE WINCOM 2023).

## Objective

Investigate signaling overhead reduction through multi-tier Conditional Handover (CHO) in LEO satellite networks. The purpose of handover (HO) is to maintain the UE's connection to the network and minimize service interruptions.


# $\color{yellow}{\textsf{How can we reduce signaling?}}$ 
## Implementation - V1.0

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

The proposed model (Proposed Conditional Handover) assumes one preparation batch and shared configuration delivery for three successive target cells.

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

<img width="840" height="630" alt="v1_comp_paper_1" src="https://github.com/user-attachments/assets/e7ade05f-a345-478f-8b82-2f1022dd08ab" />




### 6. Signaling Overhead Reduction

The percentage reduction in counted events relative to the simplified baseline is:

```math
R = \frac{S_{\text{baseline}} - S_{\text{proposed}}}{S_{\text{baseline}}} \times 100\%
```

```math
R = \frac{21 - 15}{21} \times 100\% \approx 28.57\%
```

<img width="840" height="630" alt="v1_sig_oh_1" src="https://github.com/user-attachments/assets/3756c9ee-fd73-4c9b-9765-9b6619701f43" />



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


# $\color{yellow}{\textsf{When should the UE execute a handover?}}$ 
## Implementation — V2.0 - Dynamic Mobility Model

### Objective

Extend the Version 1 signaling-counting model with a separate mobility model that determines when a stationary UE should change its serving cell based on location-based execution conditions.

### Simulation Parameters

| Parameter | Value |
|---|---:|
| Number of UEs | 1 |
| Number of cells | 4 |
| Reference satellite altitude | 600 km |
| Assumed beam movement speed | 7.56 km/s |
| Beam diameter | 50 km |
| Beam radius | 25 km |
| Cell centre spacing | 40 km |
| Along-track coverage overlap | 10 km |
| UE position | 0 km |
| Source distance threshold | 22 km |
| Target distance threshold | 23 km |
| Simulation duration | 20 s |
| Time step | 0.1 s |

### Mathematical Model

**Cell radius and along-track coverage overlap**

```math
r = \frac{D_{\text{beam}}}{2} = 25\ \text{km}
```

```math
L_{\text{overlap}} = D_{\text{beam}} - D_{\text{spacing}} = 10\ \text{km}
```

**Dynamic cell position**

```math
x_j(t) = x_j(0) + vt
```

Here, `j` is the cell index, `t` is the simulation time and `v` is the assumed beam movement speed. The initial cell positions are -25, -65, -105 and -145 km.

**Distance between the UE and each cell centre**

```math
d_j(t) = |x_{\text{UE}} - x_j(t)|
```

**Location-based handover conditions**

```math
d_{\text{source}}(t) \geq 22\ \text{km}
```

```math
d_{\text{target}}(t) \leq 23\ \text{km}
```

A handover is executed when both conditions are satisfied and the closest cell is different from the current serving cell. Successful access is assumed.

### Results

| Handover | Time (s) | Source distance (km) | Target distance (km) |
|---|---:|---:|---:|
| A → B | 6.30 | 22.63 | 17.37 |
| B → C | 11.60 | 22.70 | 17.30 |
| C → D | 16.80 | 22.01 | 17.99 |

Total handovers: 3. Final serving cell: D.

### Simulation Figures

**Figure 1 — Dynamic Satellite Cell Movement**


<img width="840" height="630" alt="v2_dyn_sat_mov" src="https://github.com/user-attachments/assets/2e490b86-dc3c-4c94-8e4e-7ceb5892db9e" />


Cell centre positions over time, with the UE remaining stationary at 0 km.

**Figure 2 — Distance Between UE and Cell Centres**

<img width="840" height="630" alt="v2_dst_btw" src="https://github.com/user-attachments/assets/b4845007-52a7-43fd-8341-1f1d8f57f044" />


The distance between the UE and each moving cell centre. The 25 km boundary represents the assumed coverage radius.

**Figure 3 — Location-Based Handover**

<img width="840" height="630" alt="v2_lbho" src="https://github.com/user-attachments/assets/1d37787c-3a65-4920-843d-506c40153201" />


The serving cell changes when the location-based conditions are satisfied.



### Assumptions and Limitations

- One-dimensional, constant-speed beam movement; no orbital propagation model.
- Cell spacing, distance thresholds and time step are illustrative modeling choices, not reported paper parameters.
- Satellite altitude is defined but does not affect the current position calculation. The initial positions encode the cell spacing directly.
- Handover success is assumed; radio measurements, propagation delay, resource admission and configuration validity are not modeled.
- V2 implements location-based execution logic, not the complete CHO signaling procedure. V1 signaling accounting has not yet been integrated, so V2 does not calculate signaling overhead reduction.

### How to Run V2

Open `NTN_CHO_Dynamic_Mobility.m` in MATLAB and run the script.



## $\color{yellow}{\textsf{How can we reduce signaling overhead while dynamically preparing and executing handovers?}}$
## Implementation - V3.0

The main achievement of V3 is the integration of mobility management, handover preparation, configuration storage and signaling analysis into one dynamic simulation.  

- Calculate satellite cell movement as in V2.
- Prepare target cells and store their configurations as in V1.
- Execute handovers when the location-based conditions are satisfied.
- Count signaling events at the time they occur.
- Compare baseline CHO and the proposed multi-tier CHO.

We will continue using one stationary UE and four moving cells. Adding multiple UEs can come later.

## Reference

Mehmet Izzet Saglam, "Conditional Handover for Non-Terrestrial Networks," IEEE WINCOM, 2023.

DOI: [10.1109/WINCOM59760.2023.10322919](https://doi.org/10.1109/WINCOM59760.2023.10322919)
