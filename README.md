# NTN-Conditional-Handover-Simulation
A MATLAB-based partial reimplementation of the research paper "Conditional Handover for Non-Terrestrial Networks" (IEEE WINCOM 2023).


## Objective

Investigating signaling overhead reduction through multi-tier Conditional Handover (CHO) in LEO satellite networks. 

The goal of HO is to maintain the UE's connection with the network and minimize connection interruptions.

## Current Implementation — V1.0

- Single stationary UE
- LEO satellite at 600 km altitude
- Baseline Conditional Handover
- Multi-tier Conditional Handover
>CHO triggers a handover command with a condition for a UE. The UE keeps the HO command and executes it when the condition is satisfied.
- Signaling event counting
- Performance comparison and visualization

## Preliminary Results

| Parameter | Baseline CHO | Proposed CHO |
|---|---:|---:|
| Total handovers | 3 | 3 |
| Signaling events | 21 | 15 |
| Signaling reduction | — | 28.57% |

The original paper reports a signaling overhead reduction of 33.34%. The current implementation is a simplified signaling model rather than a complete reproduction of the original simulation.

## How to Run

Open `NTN_CHO_Simulation.m` in MATLAB and run the script.



## Reference

Mehmet Izzet Saglam, "Conditional Handover for Non-Terrestrial Networks," IEEE WINCOM, 2023.

DOI: [10.1109/WINCOM59760.2023.10322919](https://doi.org/10.1109/WINCOM59760.2023.10322919)
