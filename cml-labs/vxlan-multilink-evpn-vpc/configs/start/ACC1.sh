# ACC1: access switch (Alpine Linux VM; CML sources this file at boot)
hostname ACC1
USERNAME=cisco
PASSWORD=<PASSWORD>
modprobe bonding max_bonds=0; modprobe 8021q; modprobe bridge
# bond0 = LACP (802.3ad, fast) to vPC 10: eth0 -> CE1A Ethernet1/2, eth1 -> CE1B Ethernet1/2
[ -d /sys/class/net/bond0 ] || echo +bond0 > /sys/class/net/bonding_masters
ip link set bond0 down
echo 802.3ad > /sys/class/net/bond0/bonding/mode
echo fast > /sys/class/net/bond0/bonding/lacp_rate
echo 100 > /sys/class/net/bond0/bonding/miimon
echo layer3+4 > /sys/class/net/bond0/bonding/xmit_hash_policy
ip link set eth0 down
ethtool -s eth0 speed 10000 duplex full autoneg off
echo +eth0 > /sys/class/net/bond0/bonding/slaves
ip link set eth1 down
ethtool -s eth1 speed 10000 duplex full autoneg off
echo +eth1 > /sys/class/net/bond0/bonding/slaves
ip link set bond0 up
vconfig add bond0 100
ip link set bond0.100 up
brctl addbr br0
brctl stp br0 off
brctl setfd br0 0
brctl addif br0 bond0.100
# eth2: H11 eth0 (172.16.100.11), untagged VLAN 100
brctl addif br0 eth2
ip link set eth2 up
# eth3: H12 eth0 (172.16.100.12), untagged VLAN 100
brctl addif br0 eth3
ip link set eth3 up
ip link set eth0 up
ip link set eth1 up
ip link set br0 up
