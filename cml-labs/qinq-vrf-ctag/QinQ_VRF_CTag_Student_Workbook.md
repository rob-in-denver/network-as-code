# QinQ + VRF lab: one C-tag per customer, one broadcast domain per customer

**CML labs:** `QinQ-VRF-CTag-START` (build it yourself) (build it yourself). The answer key is not published.
14 nodes: 10 IOL-XE routers and 4 IOL-L2 switches, about 2.5 GB of host RAM. Console access only.

![topology](topology.png)

## 1. Scenario

A provider sells a Layer 2 "shared segment" service to three customers. Each customer has a PE-hosted gateway
(a VRF on PE1) and three spokes spread over three access switches. Each customer has its **own C-tag VLAN** and
**its own /24**. PE1 and every spoke of that customer sit in **one broadcast domain**: they ARP for each other
directly, and the customers never see each other.

| Customer | VRF | RD | C-tag (customer VLAN) | S-tag (provider VLAN) | Subnet | PE1 | Spokes |
|---|---|---|---|---|---|---|---|
| A | CUST-A | 65000:101 | 101 | 501 | 10.0.100.0/24 | .1 | A1 .2, A2 .3, A3 .4 |
| B | CUST-B | 65000:102 | 102 | 502 | 10.0.200.0/24 | .1 | B1 .2, B2 .3, B3 .4 |
| C | CUST-C | 65000:103 | 103 | 503 | 10.3.199.0/24 | .1 | C1 .2, C2 .3, C3 .4 |

Each spoke also has `Loopback0` = **192.168.n.1/24**, where n is its site number. Spoke 1 of A, B and C all use
192.168.1.0/24. The overlap is deliberate: only the VRFs on PE1 keep the three customers' routes apart.

**Why an S-tag per customer, on top of the C-tag?** If all three customers shared one S-VLAN, the C-tag would be the
only thing separating them. Every customer broadcast would then flood to every other customer's UNI, and one
mis-tagged spoke could join another customer's segment. With one S-VLAN per customer (501/502/503), the provider
fabric isolates customers at Layer 2. The C-tag stays the customer's own VLAN, end to end. PE1 is the only box that
looks at both tags: `encapsulation dot1Q <S> second-dot1q <C>`.

## 2. Frame walk (A1 to A2)

1. A1 sends a frame from `Et0/0.101` tagged **C 101**.
2. SW1 `Et0/0` is a `dot1q-tunnel` UNI in VLAN 501. It pushes **S 501** and keeps C 101, then sends the frame out
   its trunk.
3. AGG forwards the frame inside VLAN 501 toward SW2. That MAC was learned in VLAN 501, alongside PE1, A1 and A3.
4. SW2 `Et0/0` (UNI, VLAN 501) pops S 501 and hands **C 101** to A2 `Et0/0.101`.
5. PE1 `Et0/0.101` matches **S 501 + C 101** and places the frame in **VRF CUST-A**.

Spoke-to-spoke traffic does **not** hairpin through PE1. OSPF on a broadcast segment keeps the originating spoke as
the next hop, and a traceroute from A1 to 192.168.3.1 is a single hop to 10.0.100.4.

## 3. Tasks (start lab)

The start lab has hostnames, physical ports up, and the spoke site LANs on `Loopback0`. Nothing else.

1. **S-VLANs.** On AGG and SW1-SW3: `vtp mode transparent`, VLANs 501/502/503 (do not use the reserved 1002-1005).
   The tree is loop-free, so `no spanning-tree vlan 501-503`.
2. **UNIs.** On each SWn: `Et0/0`→A*n*, `Et0/1`→B*n*, `Et0/2`→C*n*. Configure
   `switchport access vlan <S>`, `switchport mode dot1q-tunnel`, `spanning-tree bpdufilter enable`, and `no cdp enable`.
3. **NNIs.** Configure 802.1Q trunks (`nonegotiate`) allowing **only** 501-503: SWn `Et0/3`↔AGG `Et0/n`, and
   AGG `Et0/0`↔PE1 `Et0/0`.
4. **PE1 VRFs.** Create `vrf definition CUST-A|B|C` with RD 65000:101/102/103 and an IPv4 address family.
5. **PE1 QinQ termination.** Create `Et0/0.101|.102|.103` with `encapsulation dot1Q 501 second-dot1q 101` (and so on),
   `vrf forwarding`, `.1/24`, and `ip mtu 1496`.
6. **Spokes.** Configure `Et0/0.<C-tag>` with `encapsulation dot1Q <C-tag>`, `.n+1/24`, and `ip mtu 1496`.
7. **Routing.** On PE1, `router ospf 101|102|103 vrf CUST-A|B|C`, with the subinterface at `ip ospf priority 255`
   (PE1 = DR). On the spokes, `router ospf <C-tag>`, the subinterface at priority 0, and `Loopback0` as
   `ip ospf network point-to-point` in area 0.
8. **Prove it** with the checks in the Verification section.

## 4. Design notes and gotchas

- **MTU:** a spoke frame grows by 4 bytes inside the fabric (S-tag), and PE1 sends double-tagged frames. The lab
  uses `ip mtu 1496` on every subinterface. The value must be consistent, or OSPF stays in EXSTART/EXCHANGE.
  Verify with a 1496-byte DF ping between spokes.
- **The PE subinterface number is just a label.** `.101` matches the C-tag for readability, but the `encapsulation`
  line is what classifies traffic.
- **Isolation is three-layered.** First, a separate S-VLAN per customer, so a foreign MAC is never learned. Second,
  a separate VRF per customer on PE1, so there are no leaked routes and overlapping 192.168.n.0/24 is fine. Third,
  nothing routes between the VRFs (no route leaking or global default).
- **IOL-L2:** keep STP off for the S-VLANs (earlier QinQ labs on IOL-L2 showed TC storms) and BPDU-filter the UNIs.

## 5. Verification 

The lab's grader runs read-only show and ping commands over the CML console server and grades 157 points.

| Area | What it proves |
|---|---|
| Fabric | 3 dot1q-tunnel UNIs per access switch, each pushing the right S-tag; every NNI allows exactly 501-503 |
| Shared broadcast domain | AGG learns PE1 + all 3 spokes of a customer in that customer's S-VLAN; every spoke pings PE1 and every peer spoke; spoke ARP lists PE1 + peers directly |
| VRFs | PE1 VRF/RD/interface binding; S+C tag termination; 3 OSPF FULL neighbors per VRF; overlapping 192.168.1-3.0/24 points at the right customer's spokes; ARP per VRF = exactly PE + 3 spokes |
| Spoke-to-spoke | Route to a peer spoke's LAN goes direct via that spoke (no PE hairpin); 1496-byte DF ping |
| Isolation (negative) | No other customer's MAC in an S-VLAN; PE1 VRF pings to other customers fail; every spoke fails to reach the other customers' PE address and same-site spoke; global table holds no customer prefixes |


