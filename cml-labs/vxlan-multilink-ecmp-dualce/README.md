# VXLAN over multi-link tagged Ethernet, dual CE / dual switch per site: per-flow ECMP across 8 (to 20) uplinks, HSRP-split gateways

Each of three sites has **two Cat8000v CEs and two site switches**; each CE has one link (a single 40G or 100G port in production) to its switch, and each switch has four uplinks to the provider aggregation switch, so a site still has **8 uplinks and 16 unique dot1q tags** (odd to DC1, even to DC2). The site LAN is routed at the CEs with two HSRP groups, and VNI 10100 is a routed transit segment in VRF OVL, so both CEs carry traffic. 32 nodes (8 Cat8000v, 14 IOL-L2, 10 net-tools), about 48 GB RAM.

![Topology](topology.png)

This is the **student (start) edition** of a Cisco Modeling Labs practice lab. The solved lab, solution configurations,
grader output and answer key are not published.

| File | What |
|---|---|
| `start.yaml` | CML 2.9 lab to import (start state: hostnames, ports up, loopbacks, hosts and access layer; you build the rest) |
| `configs/start/*` | The same per-node start configs as in the YAML |
| `VXLAN_DualCE_ECMP_Student_Workbook.pdf` / `.md` | Student workbook: design, addressing, tasks and what to verify |
| `Addressing_Plan.csv` | Full addressing and tagging plan |
| `topology.png` | Topology drawing |

No device passwords are used (console access only).
