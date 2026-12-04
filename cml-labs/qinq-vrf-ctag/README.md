# QinQ + VRF: one C-tag per customer, one broadcast domain per customer

Three customers share a provider QinQ fabric. Each customer has its own C-tag (A 101, B 102, C 103) and its own S-VLAN (501, 502, 503), so PE1 and all three spokes of a customer sit in one broadcast domain, and PE1 terminates `dot1q <S> second-dot1q <C>` into VRF CUST-A/B/C. Spoke LANs (192.168.n.0/24) overlap on purpose; only the VRFs keep them apart. OSPF per VRF, PE1 as DR. 14 nodes (10 IOL-XE, 4 IOL-L2), about 2.5 GB RAM.

![Topology](topology.png)

This is the **student (start) edition** of a Cisco Modeling Labs practice lab. The solved lab, solution configurations,
grader output and answer key are not published.

| File | What |
|---|---|
| `start.yaml` | CML 2.9 lab to import (start state: hostnames, ports up, spoke LANs; you build the rest) |
| `configs/start/*.cfg` | The same per-node start configs as in the YAML |
| `QinQ_VRF_CTag_Student_Workbook.pdf` / `.md` | Student workbook: design, addressing, tasks and what to verify |
| `Addressing_Plan.csv` | Full addressing and tagging plan |
| `topology.png` | Topology drawing |

Pre-shared keys are written as `<PSK>`; pick your own. No device passwords are used (console access only).
