# QinQ + VRF + DMVPN lab: C-tag per customer, S-tag per spoke, one C-VLAN SVI per customer

**CML labs:** `QinQ-VRF-DMVPN-START` (build it yourself) (build it yourself). The answer key is not published.
The lab has 15 nodes: 9 IOL-XE spokes, an IOL-XE PE1, 4 IOL-L2 switches and a Cat8000v HUB, using about 8 GB of host RAM.
This is a separate lab. The simpler `QinQ-VRF-CTag` lab (one S-tag per customer, OSPF on PE1) is unchanged.

![topology](topology.png)

## 1. Design in one paragraph

Each customer keeps **one C-tag** on every spoke (A 101, B 102, C 103). Each **spoke** gets its **own S-tag** in the provider
fabric (A1-A3 511-513, B1-B3 521-523, C1-C3 531-533). **PE1 stays simple.** For each spoke it has one EFP,
`encapsulation dot1q <S> second-dot1q <C>` with `rewrite ingress tag pop 2 symmetric`, which lands in that customer's
**`bridge-domain <C>`**. The aggregate **C-VLAN SVI `BDI<C>`** sits in VRF CUST-x and is the customer's single gateway on one
shared /24. One more EFP per customer (C-tag only) hands the same bridge-domain to the **HUB**. PE1 runs no routing protocol.
All of the complexity sits on the HUB: front-door VRFs, three DMVPN phase 3 clouds with IKEv2/IPsec, EIGRP, and a
zone-based firewall that lets **C initiate to A** (stateful), keeps **A from initiating to C**, and isolates **B**.

| Customer | C-tag | Spoke S-tags | Underlay /24 (PE1 BDI .1, HUB .254, spokes .2-.4) | PE1 | HUB fVRF / tunnel | DMVPN subnet | Spoke LANs |
|---|---|---|---|---|---|---|---|
| A | 101 | 511, 512, 513 | 10.0.100.0/24 | BDI101, VRF CUST-A, RD 65000:101 | UL-A / Tunnel101 | 172.31.101.0/24 | 10.101.1-3.0/24 |
| B | 102 | 521, 522, 523 | 10.0.200.0/24 | BDI102, VRF CUST-B, RD 65000:102 | UL-B / Tunnel102 | 172.31.102.0/24 | 10.102.1-3.0/24 |
| C | 103 | 531, 532, 533 | 10.3.199.0/24 | BDI103, VRF CUST-C, RD 65000:103 | UL-C / Tunnel103 | 172.31.103.0/24 | 10.103.1-3.0/24 |

The spoke LANs are unique here, unlike the simple lab, because the HUB routes A and C to each other in one table.
Full plan: `docs/Addressing_Plan.csv`.

## 3. Gotchas found while building

1. **IOL-XE has no zone-based firewall.** `zone security` and `class-map type inspect` are rejected. Reflexive ACLs parse,
   but they aren't a real stateful firewall. The HUB is therefore a **Cat8000v 17.16.1a** (6 GB, 2 vCPU).
2. **A fresh Cat8000v has no boot licence level.** At first boot it silently drops every `crypto ikev2` and `zone` line.
   The lab configs include `license boot level network-advantage addon dna-advantage`, but it only takes effect after one
   reload. In the start lab, do it by hand: `write memory`, `reload`.
3. **Phase 3 shortcuts take a few seconds.** NHRP resolution plus spoke-to-spoke IKEv2 means the first packets go via
   the HUB. The grader sends traffic first, waits 12 seconds, then traces. Idle shortcuts age out after a few minutes.
4. **MTU.** The underlay uses `ip mtu 1496` (QinQ on IOL-L2). The tunnels use `ip mtu 1400` and `ip tcp adjust-mss 1360`
   for GRE + IPsec.
5. **`ip local-proxy-arp` adds `ip route-cache same-interface`** to the BDI automatically. That's expected: PE1 hairpins
   spoke-to-spoke underlay packets on the same BDI.
6. **TCP policy test.** Every spoke runs `service tcp-small-servers` (echo/discard/chargen on TCP 7/9/19) and
   `ip tcp synwait-time 5`. IOL-XE's `ip http server` and SSH show LISTEN but refuse connections, so the grader telnets
   to port 7. C-to-A TCP opens; A-to-C TCP times out and the A-to-C drop counters rise.

## 4. Tasks (start lab)

The start lab has hostnames, physical ports up, spoke LANs on Loopback0, and the HUB licence line, which still needs a
reload.

1. On AGG and SW1-SW3, create S-VLANs 511-513, 521-523 and 531-533 (`vtp mode transparent`, STP off for them). On each SWn,
   make Et0/0, Et0/1 and Et0/2 dot1q-tunnel UNIs in VLANs 51n, 52n and 53n. Prune each NNI to its site's three S-VLANs;
   AGG Et0/0 to PE1 carries all nine.
2. On PE1, create VRFs CUST-A/B/C. On Et0/0, add one EFP per spoke (S + C, pop 2, `bridge-domain <C> split-horizon group 1`).
   On Et0/1, add one EFP per customer C-tag (pop 1, `bridge-domain <C>`). Configure BDI101/102/103 in the VRFs as `.1/24`
   with `ip local-proxy-arp`, `no ip redirects` and `ip mtu 1496`.
3. On the HUB: `write memory` and `reload` to activate the licence. Then configure fVRFs UL-A/B/C on Gi1.101/102/103
   (`.254/24`), IKEv2 keyrings and profiles per fVRF, IPsec transport-mode profiles, and Tunnel101/102/103
   (mGRE, `tunnel vrf`, NHRP `redirect`, key = C-tag, `no ip split-horizon eigrp`). Add EIGRP AS 101/102/103 with
   101 and 103 redistributing into each other, ZBF zones A/B/C, the C-to-A inspect zone-pair, and the A-to-C drop zone-pair (for visible drop counters).
4. On each spoke, configure `Et0/0.<C>` `.n+1/24`, the IKEv2/IPsec profile, and Tunnel0 (NHS `172.31.<C>.1`,
   NBMA `.254`, `ip nhrp shortcut`), plus EIGRP `<C>` for the tunnel subnet and the LAN.
5. **Prove it** with the checks in the Verification section.

Pick your own pre-shared key per customer; this guide writes it as `<PSK>`.

## 5. Verification

The lab's grader is read-only (show, ping, traceroute) and grades 206 points:

| Area | Checks |
|---|---|
| Fabric | 3 dot1q-tunnel UNIs per switch with a unique S-tag per spoke; NNIs carry only their site's S-VLANs; AGG-PE1 carries all 9 |
| PE1 aggregate SVI | VRF-to-BDI binding; each bridge-domain = BDI + all 3 spoke S-tag EFPs (split-horizon group 1) + HUB EFP; BDI gateway/proxy-ARP/no-redirects; per-VRF ARP = PE + HUB + 3 spokes; underlay isolation between VRFs; no routing protocol on PE1 |
| HUB | 3 NHRP registrations, 3 IKEv2 SAs (per fVRF) and 3 EIGRP neighbors per cloud; IPsec SAs encrypting; tunnels in zones; exactly one A-to-C zone-pair; **live inspect session** while A1 pings C1 |
| Spokes | Underlay reaches PE1 and HUB; NHS UP + EIGRP; can't reach other customers' gateways; **1-hop phase 3 shortcut** with a spoke-to-spoke IKEv2 SA; **split-horizon** (peer ARP = PE1 BDI MAC) |
| Policy | C1 (and C2/C3) to A LAN ping and TCP (telnet port 7) succeed, with a live C => A inspect session; A1 to C LAN ping and TCP fail and the A-to-C drop counters rise; B to A/C and A/C to B fail with no route |


