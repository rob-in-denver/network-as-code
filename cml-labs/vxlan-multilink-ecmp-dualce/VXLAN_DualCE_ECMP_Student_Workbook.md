# VXLAN over multi-link tagged Ethernet, dual CE / dual switch per site: per-flow ECMP across 8 (to 20) uplinks, HSRP-split gateways

**Lab file:** `start.yaml` (VXLAN-DualCE-ECMP-START)
**Platform:** CML 2.9, Cat8000v 17.16.1a (CE/DC VTEPs), IOL-L2 17.16.1a (switches), net-tools containers (iperf3 3.12)
**Size:** 32 nodes, all licensed (8 Cat8000v, 14 IOL-L2, 10 net-tools), about 48 GB node RAM, 55 links. Variant of the single-CE
lab `vxlan-multilink-ecmp` (same tag plan, same DCs).

![topology](topology.png)

## 1. Scenario

Each of the three customer sites now has **two CE routers and two site switches**. CE-A connects to SW-A and CE-B to SW-B,
each over **one link** (a single 40G or 100G port in production; one virtual NIC in the lab). Each switch has **four
physical uplinks** to the provider aggregation switch, so a site still has **8 uplinks and 16 tags**. Every uplink carries
**two unique 802.1Q tags**: the **odd tag goes to DC1** and the **even tag to DC2**. The hosts sit on one access switch
(ACC) that is dual-homed to both CEs. Both CEs must carry traffic, the site must survive the loss of an uplink, a whole
CE or a whole switch, and the design must still scale to 20 uplinks per site (10 per switch).

| Layer | Nodes | Role |
|---|---|---|
| Hosts | H11-H32 (2 per site), S11/S12 (DC1), S21/S22 (DC2) | net-tools, MTU 1450, iperf3; H<s>1 gateway = HSRP group 1, H<s>2 = group 2 |
| Access | ACC1-3, DSW1-2 (IOL-L2) | VLAN 100 access ports; ACC Et0/0 to CE-A Gi2, Et0/1 to CE-B Gi2 (given in both editions) |
| Edge / overlay | CE1A-CE3B (6), DC1-2 (Cat8000v) | VTEP on Loopback0; VRF OVL: site/DC LAN, BDI100 on VNI 10100 (routed transit), OSPF 2; HSRP on the site LAN |
| Site switches | SW1A-SW3B (6, IOL-L2) | Et0/0 to its CE Gi1 (8 tags; 40/100G in production), uplinks Et1/0-Et1/3 (2 tags each) |
| Provider | AGG1-3 (IOL-L2) | Et1/0-Et1/3 from SW-A (uplinks 1-4), Et2/0-Et2/3 from SW-B (uplinks 5-8), Et0/0 odd tags to DC1, Et0/1 even tags to DC2 |

## 2. Tag and address plan

For site *s* (1-3) and uplink *k* (1..N), exactly as in the single-CE lab:

* **odd tag** = s·100 + 2k − 1 → **DC1**; **even tag** = s·100 + 2k → **DC2**. Every tag is unique in the lab.
* Uplinks **k = 1..N/2 belong to SW-A / CE-A**, **k = N/2+1..N to SW-B / CE-B**. At N = 8, CE1A owns tags 101-108 and CE1B owns 109-116.
* Each tag is a routed **/30, 10.(100+s).(tag mod 100).0/30**, CE .1 and DC .2 (global table, OSPF 1).
* VTEP loopbacks: CE<s>A 10.255.s.1, CE<s>B 10.255.s.2, DC1 10.255.0.11, DC2 10.255.0.12. DCI 10.199.0.0/30.
* Overlay (VRF OVL): BDI100 172.31.0.0/24 (CE<s>A .s1, CE<s>B .s2, DC1 .101, DC2 .102). Site LAN 172.16.(10·s).0/24 (CE-A .2, CE-B .3,
  **HSRP group 1 VIP .1 active on CE-A**, **group 2 VIP .254 active on CE-B**). DC LANs 172.16.101.0/24 and 172.16.102.0/24 (DC .1).
* Hosts: H<s>1 = .11 (gateway .1), H<s>2 = .12 (gateway .254). Servers S<d><v> = 172.16.(100+d).(10·d+v).

| Uplink k | switch / port | AGG port | CE | tag to DC1 (site 1/2/3) | tag to DC2 (site 1/2/3) |
|---|---|---|---|---|---|
| 1 | SW-A Et1/0 | Et1/0 | CE-A | 101 / 201 / 301 | 102 / 202 / 302 |
| 2 | SW-A Et1/1 | Et1/1 | CE-A | 103 / 203 / 303 | 104 / 204 / 304 |
| 3 | SW-A Et1/2 | Et1/2 | CE-A | 105 / 205 / 305 | 106 / 206 / 306 |
| 4 | SW-A Et1/3 | Et1/3 | CE-A | 107 / 207 / 307 | 108 / 208 / 308 |
| 5 | SW-B Et1/0 | Et2/0 | CE-B | 109 / 209 / 309 | 110 / 210 / 310 |
| 6 | SW-B Et1/1 | Et2/1 | CE-B | 111 / 211 / 311 | 112 / 212 / 312 |
| 7 | SW-B Et1/2 | Et2/2 | CE-B | 113 / 213 / 313 | 114 / 214 / 314 |
| 8 | SW-B Et1/3 | Et2/3 | CE-B | 115 / 215 / 315 | 116 / 216 / 316 |

The full plan, with every /30, port, BDI, VIP and host, is in `Addressing_Plan.csv`.

## 3. Tasks

The start lab has hostnames, ports up, the VTEP loopback addresses, the access layer (ACC/DSW) and the addressed hosts and
servers (with their default gateways). The DC servers already run `iperf3 -s` on ports 5201-5212.

1. **Transport VLANs (SW<s>A/B, AGG1-3).** On each site switch create its 8 tags and trunk exactly the pair {odd, even} of uplink
   *k* on its uplink port, and all 8 on Et0/0 toward its CE. On AGG create all 16, trunk each pair on its uplink port, only the
   odd tags toward DC1 and only the even tags toward DC2.
2. **Tagged underlay (CEs, DCs).** One dot1q subinterface per tag with the /30 from the plan; OSPF 1 area 0 point-to-point (cost
   10, DCI cost 1), BFD. Each CE must install **N/2 equal-cost paths to each DC loopback** (its own tags only).
3. **Per-flow hashing.** CEF hashes outer source/destination IP *and* L4 ports.
4. **Overlay.** VRF OVL on all 8 VTEPs. VNI 10100 on nve1 (source Loopback0, static ingress replication to the 7 other VTEPs),
   bridge-domain 100 with **only** the VNI, and BDI100 in VRF OVL with OSPF 2. Put the site LAN (CE Gi2) and the DC LAN (DC Gi5)
   in VRF OVL, advertised by OSPF 2. DC1/DC2 must be DR/BDR on BDI100.
5. **First-hop redundancy.** HSRP v2 on the site LAN: group 1 (.1) active on CE-A, group 2 (.254) active on CE-B, each CE
   standby for the other group, sub-second timers, preemption, and tracking so a CE that cannot reach either DC VTEP gives up
   its group.
6. **Prove it.** Every host reaches every DC server and a host at another site. Many flows use all 8 uplinks of every site
   (both switches) and all 16 tags; both CEs of every site carry traffic in both directions. Odd tags carry only DC1 traffic,
   even tags only DC2 traffic. Measure the outage for an uplink failure, a CE failure and a switch failure.

*(Design rationale omitted in the student edition.)*

## 5. Verification

Check your build with show commands, ping and iperf3 (the hosts and the DC servers are already running iperf3):

* **Transport:** per-switch trunk allow-lists (8 tags toward the CE, a pair per uplink) and the AGG trunks to the DCs (odd tags only to DC1, even only to DC2) match the plan.
* **Underlay:** OSPF 1 and BFD on every tag; each CE has **N/2 equal-cost paths to each DC loopback** using only its own tags; CEF hashes on L4 ports.
* **Overlay:** each VTEP has VNI 10100 with 7 peers; BDI100 in VRF OVL has OSPF 2 adjacencies, with DC1 and DC2 as DR and BDR; each DC learns every site LAN from **both** CEs.
* **HSRP:** group 1 is active on CE-A and group 2 on CE-B, each CE is standby for the other, and tracking releases a group when its CE cannot reach either DC VTEP.
* **Reachability:** every host reaches every DC server and a host at another site, including a 1450-byte DF ping.
* **Distribution:** many parallel iperf3 flows use all 8 uplinks of every site (both switches) and all 16 tags, both CEs carry traffic in both directions, odd tags carry only DC1 traffic and even tags only DC2 traffic.
* **Failure:** measure the outage when you shut an uplink, power off a site switch and power off a CE (send paced UDP from hosts behind each gateway and count the lost datagrams).

**Honest numbers.** CML virtual links and the IOL-L2 software data plane cap throughput (tens of Mbit/s per site); the tests prove distribution and convergence, not line rate.
