# QinQ + VRF + DMVPN: C-tag per customer, S-tag per spoke, zone-based firewall hub

Each customer keeps one C-tag on every spoke (A 101, B 102, C 103) and every spoke gets its own S-tag (511-533). PE1 aggregates each customer's spoke EFPs into one bridge-domain and BDI in VRF CUST-x (split-horizon between spokes). A Cat8000v hub adds front-door VRFs, DMVPN phase 3 with IKEv2/IPsec and EIGRP, and a zone-based firewall: C may initiate to A, A cannot initiate to C, B is isolated. 15 nodes, about 8 GB RAM.

![Topology](topology.png)

This is the **student (start) edition** of a Cisco Modeling Labs practice lab. The solved lab, solution configurations,
grader output and answer key are not published.

| File | What |
|---|---|
| `start.yaml` | CML 2.9 lab to import (start state: hostnames, ports up, spoke LANs; you build the rest) |
| `configs/start/*.cfg` | The same per-node start configs as in the YAML |
| `QinQ_VRF_DMVPN_Student_Workbook.pdf` / `.md` | Student workbook: design, addressing, tasks and what to verify |
| `Addressing_Plan.csv` | Full addressing and tagging plan |
| `topology.png` | Topology drawing |

Pre-shared keys are written as `<PSK>`; pick your own. No device passwords are used (console access only).
