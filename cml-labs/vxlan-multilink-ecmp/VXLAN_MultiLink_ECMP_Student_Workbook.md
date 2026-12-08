# VXLAN over multi-link tagged Ethernet: per-flow ECMP across 8 (to 20) uplinks, odd tags to DC1, even tags to DC2

**Lab file:** `start.yaml` (VXLAN-MultiLink-ECMP-START)
**Platform:** CML 2.9, Cat8000v 17.16.1a (CE/DC VTEPs), IOL-L2 17.16.1a (switches), net-tools containers (iperf3 3.12)
**Size:** 26 nodes, all licensed (5 Cat8000v, 11 IOL-L2, 10 net-tools), about 30 GB node RAM, 49 links

![topology](topology.png)

## 1. Scenario

Three customer sites each connect to a provider aggregation switch over **eight physical Ethernet uplinks**. The site
switch carries **two unique 802.1Q tags on every uplink**. The provider carries the **odd tag of each uplink to DC1** and the
**even tag to DC2**. The customer runs a **VXLAN overlay on its CE routers**, so the site LANs and both DC server LANs share
one Layer 2 segment (VLAN 100 = VNI 10100). The goal is to use every uplink and every tag. A single flow has to stay on one
path (no reordering), but many flows have to spread across all 8 uplinks toward each DC. The design must also scale to 20 uplinks.

| Layer | Nodes | Role |
|---|---|---|
| Hosts | H11-H32 (2 per site), S11/S12 (DC1), S21/S22 (DC2) | net-tools containers, 172.16.100.0/24, MTU 1450, iperf3 |
| Access | ACC1-3, DSW1-2 (IOL-L2) | VLAN 100 access ports, trunk to the CE/DC router (given in both editions) |
| Overlay | CE1-3, DC1-2 (Cat8000v) | VTEP on Loopback0, bridge-domain 100 = LAN EFP + VNI 10100, static ingress replication |
| Site switch | SW1-3 (IOL-L2) | Et0/0 trunk to CE Gi1 (16 tags; one 40/100G port in production), uplinks Et1/0-Et2/3 (2 tags each) |
| Provider | AGG1-3 (IOL-L2) | uplinks Et1/0-Et2/3 from the site, Et0/0 = odd tags to DC1, Et0/1 = even tags to DC2 |

## 2. Tag and address plan

For site *s* (1-3) and uplink *k* (1..N):

* **odd tag** = s·100 + 2k − 1, which goes to **DC1**; **even tag** = s·100 + 2k, which goes to **DC2**.
* So site 1 uses 101-116, site 2 uses 201-216 and site 3 uses 301-316. At N = 20 the ranges are 101-140 / 201-240 / 301-340. Every tag is unique in the lab.
* Each tag is a routed **/30, 10.(100+s).(tag mod 100).0/30**, with the CE on .1 and the DC on .2. For example, tag 107 is 10.101.7.0/30, carried on uplink 4 to DC1.
* VTEP loopbacks are CE1-3 10.255.0.1-3, DC1 10.255.0.11 and DC2 10.255.0.12. The DCI is 10.199.0.0/30.
* Hosts are at 172.16.100.(10·s + v) and servers at 172.16.100.(100 + 10·d + v).

| Uplink k | SW/AGG port | tag to DC1 (site 1/2/3) | tag to DC2 (site 1/2/3) |
|---|---|---|---|
| 1 | Et1/0 | 101 / 201 / 301 | 102 / 202 / 302 |
| 2 | Et1/1 | 103 / 203 / 303 | 104 / 204 / 304 |
| 3 | Et1/2 | 105 / 205 / 305 | 106 / 206 / 306 |
| 4 | Et1/3 | 107 / 207 / 307 | 108 / 208 / 308 |
| 5 | Et2/0 | 109 / 209 / 309 | 110 / 210 / 310 |
| 6 | Et2/1 | 111 / 211 / 311 | 112 / 212 / 312 |
| 7 | Et2/2 | 113 / 213 / 313 | 114 / 214 / 314 |
| 8 | Et2/3 | 115 / 215 / 315 | 116 / 216 / 316 |

The full plan, with every /30, port and host, is in `Addressing_Plan.csv`.

## 3. Tasks

The start lab already has hostnames, ports up, the VTEP loopback addresses, the access layer (ACC/DSW) and the addressed
hosts. The DC servers already run `iperf3 -s` on ports 5201-5212.

1. **Transport VLANs (SW1-3, AGG1-3).** Create the 16 tags per site. Trunk exactly the pair {odd, even} of uplink *k* on
   Et(k). Trunk all 16 on SW Et0/0 toward the CE. On AGG, trunk only the odd tags on Et0/0 toward DC1 and only the even
   tags on Et0/1 toward DC2. No tag may be allowed on two uplinks.
2. **Tagged underlay (CE1-3, DC1-2).** Configure one dot1q subinterface per tag (Gi1.<tag> on the CE, Gi<site>.<tag> on
   the DC) with the /30 from the plan. Run OSPF area 0 point-to-point on every tag (cost 10), with the DCI at cost 1. Add BFD.
   Raise `maximum-paths` so that a CE installs **N equal-cost paths to each DC loopback**.
3. **Per-flow hashing.** Make CEF hash on the outer source/destination IP *and* L4 ports.
4. **VXLAN overlay.** Configure VNI 10100 on nve1 (source Loopback0) with static ingress replication to the other four VTEPs.
   Bridge the LAN (Gi2 on the CE, Gi5 on the DC, VLAN 100 EFP with `pop 1`) into bridge-domain 100.
5. **Prove it.** Every host reaches every DC server. One flow uses one tag. Many flows use every uplink and every tag.
   Odd tags carry only DC1 traffic and even tags only DC2 traffic. Losing one uplink only interrupts the flows that were on it,
   for about the BFD detection time.

*(Design rationale omitted in the student edition.)*

## 5. Verification

Check your build with show commands, ping and iperf3 (the hosts and the DC servers are already running iperf3):

* **Transport:** the trunk allow-lists on SW1-3 and AGG1-3 match the plan exactly, and no tag is allowed on two uplinks.
* **Underlay:** every tag has an OSPF point-to-point adjacency (cost 10) and BFD session; each CE has **N equal-cost paths to each DC loopback**, only odd tags toward DC1 and only even tags toward DC2.
* **Hashing:** CEF load-sharing includes L4 ports.
* **Overlay:** nve1 has VNI 10100 with the four other VTEPs as peers, the bridge-domain holds the LAN EFP and the VNI, and every host reaches every DC server (including a 1450-byte DF ping).
* **Per-flow behaviour:** one TCP flow (for example H11 to S11, `iperf3 -c <server> -p <port>`) rides exactly one tag in each direction. Many parallel flows (`-P 16` or more, from several hosts) light up all 8 uplinks and all 16 tags at a site, and the odd tags carry only DC1 traffic while the even tags carry only DC2 traffic. Compare the interface counters on the site switch uplinks (`show interfaces`) and the per-tag counters on the CE (`show vlans`).
* **Failure:** shut one uplink on a site switch during a test. Only the flows hashed onto that uplink are interrupted, for about the BFD detection time.

**Honest numbers.** CML virtual links and the IOL-L2 software data plane cap real throughput (tens of Mbit/s per site), so the tests prove **distribution**, not line rate.
