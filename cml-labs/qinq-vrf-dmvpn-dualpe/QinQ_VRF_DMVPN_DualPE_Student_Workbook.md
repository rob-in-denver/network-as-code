# QinQ + VRF + DMVPN dual-PE / dual-hub lab: two C-tags per spoke, L3 underlay on the PEs, MP-BGP to the hubs

**CML labs:** `QinQ-VRF-DMVPN-DualPE-START` (build it yourself) (build it yourself). The answer key is not published.
18 nodes: 9 IOL-XE spokes, 2 IOL-XE PEs, 5 IOL-L2 switches (SW1-SW3, AGG1, AGG2) and 2 Cat8000v hubs, about 12 GB of node RAM.
It is a new variant of `QinQ-VRF-DMVPN` (single PE, single hub), which stays as it is.

![topology](topology.png)

## 1. Design in one paragraph

Every spoke now has **two QinQ attachments**. Plane 1 keeps the original C-tags (A 101, B 102, C 103) under the
original per-spoke S-tags (511-513, 521-523, 531-533) and lands on **PE1**. Plane 2 adds a **second C-tag per customer**
(A 201, B 202, C 203) under a **second, unique S-tag per spoke** (611-613, 621-623, 631-633) and lands on **PE2**. On both PEs
the spoke underlay is **Layer 3 and terminates on the PE**: one aggregate C-VLAN SVI (`BDI<C>`) per customer in VRF CUST-x is
every spoke's gateway, and the hub is no longer in that subnet. PE1 hands the three customer VRFs to **HUB1**, PE2 to **HUB2**,
each over **one global link with one eBGP VPNv4 session** (MP-BGP with BGP labels), so no per-VRF subinterfaces or IGPs are
needed in the transit. Each hub terminates one DMVPN cloud per customer (phase 3, IKEv2/IPsec, EIGRP) inside a per-customer
overlay VRF (OVL-A/B/C). The only path between two customers is a deliberate, firewalled **VASI link between OVL-C and OVL-A**:
**C may initiate to A**, **A cannot initiate to C**, **B is isolated**, on both hubs. Cloud 1 is preferred; if HUB1 or its path
fails, every spoke moves to cloud 2 within about 20 seconds with the same policy.

| Customer | Plane 1: C-tag / S-tags / PE1 subnet | Plane 2: C-tag / S-tags / PE2 subnet | RT (CUST-x) | HUB1 / HUB2 NBMA | DMVPN cloud 1 / cloud 2 | Spoke LANs |
|---|---|---|---|---|---|---|
| A | 101 / 511-513 / 10.0.100.0/24 | 201 / 611-613 / 10.0.101.0/24 | 65000:101 | 10.255.1.101 / 10.255.2.201 | 172.31.101.0/24 / 172.31.201.0/24 | 10.101.1-3.0/24 |
| B | 102 / 521-523 / 10.0.200.0/24 | 202 / 621-623 / 10.0.201.0/24 | 65000:102 | 10.255.1.102 / 10.255.2.202 | 172.31.102.0/24 / 172.31.202.0/24 | 10.102.1-3.0/24 |
| C | 103 / 531-533 / 10.3.199.0/24 | 203 / 631-633 / 10.3.200.0/24 | 65000:103 | 10.255.1.103 / 10.255.2.203 | 172.31.103.0/24 / 172.31.203.0/24 | 10.103.1-3.0/24 |

| Item | Value |
|---|---|
| PE gateway / spokes | `.1` on `BDI<C>` / spoke n = `.n+1` on `Et0/0.<C1>` (plane 1) and `Et0/1.<C2>` (plane 2) |
| Core links (global) | PE1 Et0/1 10.254.1.1/30 - HUB1 Gi1 10.254.1.2/30; PE2 Et0/1 10.254.2.1/30 - HUB2 Gi1 10.254.2.2/30 |
| BGP | PEs AS 65000, hubs AS 65100; router-ids PE1 10.254.255.11, PE2 .12, HUB1 .21, HUB2 .22 |
| RDs | CUST-x: `<AS>:<C-tag of that plane>` (PE1 65000:101, PE2 65000:201, HUB1 65100:101, HUB2 65100:201 for A); OVL-x: 65100:`<plane><C1>` (HUB1 OVL-A 65100:1101) |
| VASI (per hub) | `vasileft1` in OVL-C 10.254.9p.1/30, `vasiright1` in OVL-A 10.254.9p.2/30; BGP local-as 65103 <-> 65101 |
| EIGRP | AS 101/102/103 per customer on both clouds; tunnel bandwidth 10000, delay 1000 (cloud 1) / 2000 (cloud 2), hello 5 / hold 15 |

Full plan: `docs/Addressing_Plan.csv`.

## 2. Physical layout

| Device | Port | Plane | Role |
|---|---|---|---|
| Spoke `<cu><n>` | Et0/0 | 1 | UNI to SWn Et0/0 (A), Et0/1 (B), Et0/2 (C); subinterface `.101/.102/.103` |
| Spoke `<cu><n>` | Et0/1 | 2 | UNI to SWn Et1/0 (A), Et1/1 (B), Et1/2 (C); subinterface `.201/.202/.203` |
| SWn | Et0/0-0/2, Et1/0-1/2 | 1, 2 | `switchport mode dot1q-tunnel`, access VLAN = that spoke's S-tag for that plane |
| SWn | Et0/3 / Et1/3 | 1 / 2 | NNI trunk to AGG1 / AGG2, only this site's three S-VLANs of that plane |
| AGG1 / AGG2 | Et0/0 | 1 / 2 | trunk to PE1 / PE2 with all nine S-VLANs of the plane; Et0/1-0/3 to SW1-SW3 |
| PE1 / PE2 | Et0/0 / Et0/1 | 1 / 2 | EFPs from AGG / core link to HUB1 / HUB2 |
| HUB1 / HUB2 | Gi1 | 1 / 2 | core link to the PE (Gi2-Gi4 shut) |

The two planes share only the site switch. Plane 2 never touches AGG1, PE1 or HUB1, so losing any of them leaves plane 2 intact.

## 3. Why these choices

*(Design rationale omitted in the student edition.)*

## 4. Gotchas found while building

1. **Zones can't span VRFs, and inter-VRF ZBF via route-target leaking broke stateful return traffic** on Cat8000v 17.16.1a.
   Use a VASI pair (section 3) for the inter-VRF hop. The grader proves the return path with live `SIS_OPEN` sessions.
2. **IOL-XE has no zone-based firewall,** so both hubs are Cat8000v 17.16.1a (6 GB, 2 vCPU each).
3. **Cat8000v licence.** The configs carry `license boot level network-advantage addon dna-advantage`. On a fresh image
   that only takes effect after one reload; check `show version | include License Level` on both hubs; if it is not network-advantage, `write memory` and `reload` once.
4. **EIGRP AS per customer, not per tunnel.** A spoke has one `router eigrp <C1>` covering Tunnel1 and Tunnel2, so HUB2 must use
   the same AS (101/102/103) even though its tunnels are Tunnel201/202/203.
5. **EIGRP timers on mGRE.** Set `ip hello-interval eigrp <AS> 5` and `ip hold-time eigrp <AS> 15` explicitly on every tunnel,
   so failover isn't tied to defaults.
6. **Phase 3 shortcuts take a few seconds.** The grader sends traffic first, waits 12 seconds, then traces.
7. **MTU.** Underlay `ip mtu 1496` (QinQ on IOL-L2), tunnels `ip mtu 1400` and `ip tcp adjust-mss 1360`.
8. **TCP policy test.** Spokes run `service tcp-small-servers`; the grader telnets to port 7. Leave a held telnet with
   Ctrl-^ x then `disconnect`, or the next console session lands inside it.

## 5. Tasks (start lab)

The start lab has hostnames, physical ports up, the spoke LANs on Loopback0, and the hub licence line.

1. **Fabric.** On SW1-SW3, AGG1 and AGG2 create the S-VLANs (`vtp mode transparent`, spanning tree off for them).
   On SWn make Et0/0-0/2 dot1q-tunnel UNIs in 51n/52n/53n and Et1/0-1/2 in 61n/62n/63n. Prune Et0/3 (to AGG1) to the plane-1
   S-VLANs of the site and Et1/3 (to AGG2) to the plane-2 ones. AGG1 Et0/0 carries 511-533 to PE1, AGG2 Et0/0 611-633 to PE2.
2. **PE1 and PE2.** VRFs CUST-A/B/C with the RDs and RTs from section 1. One EFP per spoke on Et0/0 (S + C, pop 2,
   `bridge-domain <C> split-horizon group 1`) and `BDI<C>` `.1/24` with `ip local-proxy-arp`, `no ip redirects`, `ip mtu 1496`.
   Et0/1 is the global /30 to the hub with `mpls bgp forwarding`. BGP AS 65000: one eBGP VPNv4 neighbor (the hub),
   `send-community extended`, and per VRF a `network` for the customer's subnet. No IGP.
3. **HUB1 and HUB2.** Check the licence level (reload once if needed). VRFs CUST-A/B/C (underlay, RTs as on the PE) and
   OVL-A/B/C (overlay, no RTs). NBMA `Loopback<C>` per customer in CUST-x, the global /30 with `mpls bgp forwarding`, BGP AS
   65100 with the VPNv4 neighbor, an outbound route-map that permits only the CUST RTs, and per CUST VRF a `network` for the
   NBMA loopback. IKEv2 keyring/profile per fVRF, an IPsec transport-mode profile per customer, and `Tunnel<C>` (mGRE,
   `vrf forwarding OVL-x`, `tunnel vrf CUST-x`, source the NBMA loopback, NHRP `redirect`, key = C-tag, no split-horizon,
   delay/bandwidth/timers from section 1). EIGRP `address-family ipv4 vrf OVL-x autonomous-system <C1>`.
4. **The A/C exchange.** On each hub build the VASI pair, the BGP session between OVL-A and OVL-C over it (each side
   redistributes its EIGRP LANs and sends only those), redistribute BGP into EIGRP 101 and 103, and the zones and zone-pairs:
   C -> A inspected on both sides of the VASI pair, A -> C an explicit drop, nothing for B.
5. **Spokes.** `Et0/0.<C1>` and `Et0/1.<C2>` `.n+1/24`, a /32 static route to each hub's NBMA via that plane's PE gateway, the
   IKEv2/IPsec profile, Tunnel1 (NHS HUB1, cloud 1, delay 1000) and Tunnel2 (NHS HUB2, cloud 2, delay 2000), both with
   `ip nhrp shortcut`, and one `router eigrp <C1>` for both tunnel subnets and the LAN.
6. **Prove it** with the checks in the Verification section.

Pick your own pre-shared key per customer; this guide writes it as `<PSK>`.

## 6. Verification

The lab's grader grades 388 points. Everything is read-only (show, ping, traceroute, telnet to port 7) **except the failover
step**, which shuts HUB1 GigabitEthernet1 (never saved), runs the tests on HUB2, then restores it and waits for cloud 1 to
be preferred again. `--no-failover` skips that step.

| Area | Checks |
|---|---|
| Fabric | 6 dot1q-tunnel UNIs per site switch; unique S-tag per spoke on each plane; each NNI carries only its site's three S-VLANs of its plane; AGG1/AGG2 carry all 9 of their plane |
| PE1 / PE2 | VRF RDs bound to the BDIs; bridge-domain = BDI + the 3 spoke EFPs (split-horizon); BDI gateway, proxy-ARP, no redirects; per-VRF ARP = PE + 3 spokes; underlay isolation between VRFs; eBGP VPNv4 up with 3 prefixes; MPLS by BGP labels only; no overlay prefixes in VPNv4; no IGP |
| HUB1 / HUB2 | VPNv4 up with 3 prefixes and the outbound RT filter; per cloud: 3 NHRP registrations, 3 IKEv2 SAs (fVRF CUST-x / iVRF OVL-x), 3 EIGRP neighbors; fVRF holds the spoke underlay from BGP and no overlay; OVL-A/OVL-C leak only over VASI; OVL-B isolated; exactly 3 zone-pairs; VASI zones; IPsec encrypting |
| Spokes | Both underlays reach both PEs and both hub NBMAs; NHS and EIGRP to both hubs; no reach to other customers' gateways; 1-hop phase 3 shortcut with an encrypted spoke-to-spoke SA; split-horizon (peer ARP = PE1 BDI MAC); backup path to the peer LAN via Tunnel2 in the EIGRP topology |
| Policy (HUB1) | A->C and C->A routes both via Tunnel1 (same hub); C1/C2 -> A1 ICMP + TCP succeed with live sessions; A1 -> C1 ICMP + TCP fail and the drop counters rise; B isolated |
| Failover (HUB2) | All 9 spokes drop HUB1 and keep HUB2; A<->C routes both move to Tunnel2; same-customer traffic still flows; the full policy test repeated on HUB2; restore puts cloud 1 back on top |


