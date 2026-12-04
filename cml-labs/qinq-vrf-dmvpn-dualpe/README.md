# QinQ + VRF + DMVPN dual-PE / dual-hub with MP-BGP

Every spoke has two QinQ attachments: C-tags A101/B102/C103 under S 511-533 to PE1, and a second C-tag A201/B202/C203 under a second unique S-tag 611-633 to PE2. The L3 underlay terminates on the PEs (one aggregate BDI per C-tag in VRF CUST-x). Each PE carries all three customer VRFs to its hub over one global link with one eBGP VPNv4 session (BGP labels, no LDP or IGP). HUB1 and HUB2 (Cat8000v) run one DMVPN phase 3 cloud per customer in overlay VRFs OVL-A/B/C; the only inter-customer path is a firewalled VASI pair between OVL-C and OVL-A, so C may initiate to A, A cannot initiate to C, and B is isolated on both hubs. Cloud 1 is preferred and cloud 2 takes over when HUB1 fails, with the same policy. 18 nodes, about 12 GB RAM.

![Topology](topology.png)

This is the **student (start) edition** of a Cisco Modeling Labs practice lab. The solved lab, solution configurations,
grader output and answer key are not published.

| File | What |
|---|---|
| `start.yaml` | CML 2.9 lab to import (start state: hostnames, ports up, spoke LANs; you build the rest) |
| `configs/start/*.cfg` | The same per-node start configs as in the YAML |
| `QinQ_VRF_DMVPN_DualPE_Student_Workbook.pdf` / `.md` | Student workbook: design, addressing, tasks and what to verify |
| `Addressing_Plan.csv` | Full addressing and tagging plan |
| `topology.png` | Topology drawing |

Pre-shared keys are written as `<PSK>`; pick your own. No device passwords are used (console access only).
