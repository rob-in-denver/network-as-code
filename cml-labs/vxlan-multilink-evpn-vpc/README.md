# VXLAN BGP EVPN over multi-link tagged Ethernet: vPC dual-CE sites, a stretched L2VNI, per-tag routed ECMP across 8 (to 20) uplinks

Each of three sites has a **vPC pair of Nexus 9300v VTEPs (NX-OS 10.5(3)F)** with an anycast VTEP, **BGP EVPN** with the two data centres as route reflectors, a **stretched L2VNI 10100** and an **L3VNI 50000** with a distributed anycast gateway. Transport is unchanged: **8 uplinks and 16 unique dot1q tags per site** (odd to DC1, even to DC2), one routed /30 per tag. Access switches are Alpine Linux VMs running an LACP bond to the vPC pair. 32 nodes, about 84 GiB RAM in use (plan for a large CML host).

![Topology](topology.png)

This is the **student (start) edition** of a Cisco Modeling Labs practice lab. The solved lab, solution configurations,
grader output and answer key are not published.

| File | What |
|---|---|
| `start.yaml` | CML 2.9 lab to import (start state: hostnames, ports up, loopbacks, hosts and access layer; you build the rest) |
| `configs/start/*` | The same per-node start configs as in the YAML |
| `VXLAN_EVPN_vPC_Student_Workbook.pdf` / `.md` | Student workbook: design, addressing, tasks and what to verify |
| `Addressing_Plan.csv` | Full addressing and tagging plan |
| `topology.png` | Topology drawing |

Device logins: the NX-OS `admin` password and the Alpine access-switch password are written as `<PASSWORD>` in `start.yaml` and `configs/start`. Replace every `<PASSWORD>` with a lab password of your choice before you import the lab; console access on the IOL switches and the hosts needs no password.
