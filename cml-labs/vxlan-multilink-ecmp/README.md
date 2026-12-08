# VXLAN over multi-link tagged Ethernet: per-flow ECMP across 8 (to 20) uplinks, odd tags to DC1, even tags to DC2

Three customer sites each reach two data centres over **eight tagged Ethernet uplinks**, with **two unique 802.1Q tags per uplink**: the odd tag goes to DC1 and the even tag to DC2. A Cat8000v CE at each site runs a static VXLAN overlay (VNI 10100) and every tag is a routed /30 in OSPF, so CEF hashes the outer VXLAN UDP ports across all 8 equal-cost paths per data centre. The design scales to 20 uplinks. 26 nodes (5 Cat8000v, 11 IOL-L2, 10 net-tools), about 30 GB RAM.

![Topology](topology.png)

This is the **student (start) edition** of a Cisco Modeling Labs practice lab. The solved lab, solution configurations,
grader output and answer key are not published.

| File | What |
|---|---|
| `start.yaml` | CML 2.9 lab to import (start state: hostnames, ports up, loopbacks, hosts and access layer; you build the rest) |
| `configs/start/*` | The same per-node start configs as in the YAML |
| `VXLAN_MultiLink_ECMP_Student_Workbook.pdf` / `.md` | Student workbook: design, addressing, tasks and what to verify |
| `Addressing_Plan.csv` | Full addressing and tagging plan |
| `topology.png` | Topology drawing |

No device passwords are used (console access only).
