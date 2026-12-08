# VXLAN BGP EVPN over multi-link tagged Ethernet: vPC dual-CE sites, a stretched L2VNI, per-tag routed ECMP across 8 (to 20) uplinks

**Lab file:** `start.yaml` (VXLAN-EVPN-vPC-ECMP-START)
**Platform:** CML 2.9, Nexus 9300v **NX-OS 10.5(3)F** (6 CEs + 2 DCs, 10 GB / 2 vCPU each), IOL-L2 17.16.1a (site switches, AGG, DC switches),
Alpine Linux 3.21 VMs (access switches: LACP bond + bridge), net-tools containers (iperf3)
**Size:** 32 nodes of the 40-node licence (8 × 9000v, 11 × IOL-L2, 3 × Alpine, 10 × net-tools), about 100 GB nominal node RAM,
about 84 GiB measured in use on the CML host. Variant of `vxlan-multilink-ecmp-dualce` (same tag plan, same uplink layout).

![topology](topology.png)

## 1. Scenario

The dual-CE design of the previous lab had to **route** the site LAN, because static VXLAN on two CEs cannot multihome one L2
segment without loops. This lab removes that compromise. Each of the three sites still has **two CEs and two site switches**,
but the CEs are now **Nexus 9000 VTEPs in a vPC pair** with **BGP EVPN**, so both CEs bridge the same VLAN into the same
L2VNI at the same time. The site's **VLAN 100 is one stretched L2 segment** across all three sites and both data centres
(L2VNI 10100), with a **distributed anycast gateway** and **symmetric IRB** (L3VNI 50000) for anything routed.

The transport is unchanged: CE-A connects to SW-A and CE-B to SW-B over **one link each** (a 40G or 100G port in production;
one virtual NIC in the lab). Each switch has **four uplinks** to the provider aggregation switch AGG, so a site has
**8 uplinks and 16 unique dot1q tags**: on uplink *k* the **odd tag goes to DC1** and the **even tag to DC2**.

| Layer | Nodes | Role |
|---|---|---|
| Hosts | H11-H32 (2 per site), S11/S12 (DC1), S21/S22 (DC2) | net-tools, MTU 1450, iperf3. H/S x1 on VLAN 100 (bridged), S x2 on VLAN 200 (routed) |
| Access | ACC1-3 (Alpine Linux) | LACP bond0 on eth0 (to CE-A) + eth1 (to CE-B), hash layer3+4: one bundle to the vPC pair; bond0.100 bridged with the hosts on eth2-3 (VLAN 100 untagged) |
| Edge VTEPs | CE1A-CE3B (9000v) | vPC domain *s*, peer-link Po1 = Eth1/3-4, keepalive over mgmt0, vPC 10 = Eth1/2 to ACC, anycast VTEP 10.254.*s*.10 |
| Site switches | SW1A-SW3B (IOL-L2) | Et0/0 to its CE Eth1/1 (8 tags; 40/100G in production), uplinks Et1/0-Et1/3 (2 tags each) |
| Provider | AGG1-3 (IOL-L2) | Et1/0-1/3 from SW-A (uplinks 1-4), Et2/0-2/3 from SW-B (5-8), Et0/0 odd tags to DC1, Et0/1 even tags to DC2 |
| DC VTEPs | DC1, DC2 (9000v) | Eth1/1-3 from AGG1-3 (one subinterface per tag), Eth1/4 DCI, Eth1/5 to DSW; **BGP EVPN route reflectors** |
| DC LAN | DSW1-2 (IOL-L2) | trunk VLAN 100,200 to the DC; S*d*1 on VLAN 100, S*d*2 on VLAN 200 |

## 2. Tag and address plan

For site *s* (1-3) and uplink *k* (1..N; SW-A owns k = 1..N/2, SW-B owns N/2+1..N):

| Item | Value |
|---|---|
| Odd tag (to DC1) | *s*·100 + 2k − 1 → 101,103,…,115 / 201,… / 301,… |
| Even tag (to DC2) | *s*·100 + 2k → 102,104,…,116 / 202,… / 302,… |
| Tag /30 | 10.(100+*s*).(tag mod 100).0/30, CE .1, DC .2 (e.g. tag 213 → 10.102.13.0/30) |
| CE lo0 (router-id, BGP) / lo1 (NVE PIP) | 10.255.*s*.1 / .2 and 10.254.*s*.1 / .2 |
| Anycast VTEP (vPC VIP) | 10.254.*s*.10, secondary on lo1 of both CEs |
| DC lo0 / lo1 | 10.255.0.11 / .12 and 10.254.0.11 / .12 |
| vPC keepalive (mgmt0, vrf management) | 10.250.*s*.1 / .2 /30 |
| vPC backup underlay (VLAN 3901 SVI over the peer-link) | 10.198.*s*.1 / .2 /30, OSPF cost 100 |
| DCI DC1–DC2 (Eth1/4) | 10.199.0.0/30, OSPF cost 1 |
| VLAN 100 / L2VNI 10100 (stretched) | 172.16.100.0/24, anycast gateway .1 (MAC 2020.0000.00aa) on all 8 VTEPs |
| VLAN 200 / L2VNI 10200 (DCs only) | 172.16.200.0/24, gateway .1 on DC1/DC2; sites reach it via the L3VNI (type-5) |
| VRF TENANT / L3VNI | 50000, VLAN 3900 |
| Hosts | H*sv* = 172.16.100.(10*s*+*v*) plus 8 source aliases 172.16.100.(128+16(*s*−1)+8(*v*−1)+*j*); S*d*1 = 172.16.100.(100+*d*), S*d*2 = 172.16.200.(100+*d*) |

Every tag appears exactly once in the lab (48 tags for N = 8, 120 for N = 20); check this yourself. The full table is `Addressing_Plan.csv`.

## 3. Tasks

The START lab boots with: hostnames and logins, all features needed for the access layer, the keepalive addresses on mgmt0,
the loopback addresses, the physical ports, the peer-link and ACC port-channels **without** any vPC lines, and fully
configured hosts, access, site, AGG and DC switches **except** the tag trunks on SW/AGG (description and `no shutdown` only).

1. **Transport.** On every SW and AGG, trunk exactly the tags the plan gives each port (SW Et0/0: the 8 tags of its CE; SW uplink *k*:
   its two tags; AGG Et0/0: the site's odd tags; Et0/1: the even tags). Never reuse a tag.
2. **vPC.** Build vPC domain *s* on CE*s*A/CE*s*B: keepalive over mgmt0, peer-link Po1, peer-switch, peer-gateway, ARP sync,
   role priorities, vPC 10 to ACC*s*. ACC's bond0 must show both members in one aggregator with one LACP partner.
3. **Underlay.** One routed subinterface per tag on the CE (Eth1/1.*tag*) and on the DC (Eth1/*s*.*tag*), OSPF point-to-point, equal cost,
   hello 3 / dead 10. Add the DCI and a vPC backup SVI over the peer-link (infra VLAN). Enable per-flow load sharing with L4 ports and
   enough `maximum-paths` that each DC has 8 (N) equal-cost paths to every site's anycast VTEP.
4. **Overlay.** NVE on loopback1 (PIP + VIP secondary), BGP EVPN in AS 65000 with DC1/DC2 as route reflectors, ingress replication via BGP,
   L2VNI 10100 on all VTEPs, L2VNI 10200 on the DCs, VRF TENANT with L3VNI 50000, anycast gateway, `advertise virtual-rmac` +
   `advertise-pip` on the vPC pairs, type-5 for the DC-only subnet.
5. **Prove it.** Check your build with show commands and iperf3 (see Verification): it must show all 8 uplinks and all 16 tags of
   every site carrying data, both CEs of every pair forwarding, and recovery from an uplink, a site switch and a whole CE failure.

*(Design rationale omitted in the student edition.)*

## 5. Verification

Check your build with show commands, ping and iperf3 (the hosts and the DC servers are already running iperf3):

* **Hosts:** pings work; VLAN 100 is one L2 segment across sites (TTL unchanged, real MACs in the ARP table); the VLAN 200 servers are one routed hop away; 1450-byte DF pings pass.
* **Transport:** SW and AGG trunks carry exactly the tags the plan gives each port. On the ACC switch, the bond shows both members in one aggregator with one LACP partner.
* **Underlay:** OSPF is FULL on every tag with the planned timers; each DC has 8 (N) equal-cost paths to every site's anycast VTEP, and each CE has 4 to each DC with odd tags only toward DC1 and even tags only toward DC2; load-sharing includes L4 ports.
* **Overlay:** NVE VNIs are Up, NVE peers exist, BGP EVPN sessions to the route reflectors are established, type-2 and type-5 routes are present, and the vPC peer and vPC 10 are up and consistent.
* **Distribution:** many parallel iperf3 flows use all 8 uplinks and all 16 tags per site and both CEs of each pair forward traffic.
* **Failure:** measure recovery from an uplink, a site-switch and a whole-CE failure.

**Platform notes.** The 9300v does not run BFD (sessions stay Down), so rely on short OSPF timers. Its virtual data plane forwards ECMP per packet (round robin) rather than per flow, unlike hardware Nexus 9000, so one flow can show on every uplink of its CE. Expect about 84 GiB of RAM in use. CML virtual links and the IOL-L2 software data plane cap throughput; the tests prove distribution and convergence, not line rate.
