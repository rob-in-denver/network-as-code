# H21: iperf3 endpoint, VLAN 100, anycast gateway 172.16.100.1
hostname H21 2>/dev/null
ip link set eth0 mtu 1450
ip address add 172.16.100.21/24 dev eth0
ip link set eth0 up
ip route add default via 172.16.100.1
for a in 172.16.100.144 172.16.100.145 172.16.100.146 172.16.100.147 172.16.100.148 172.16.100.149 172.16.100.150 172.16.100.151; do ip address add $a/24 dev eth0; done
echo "READY" >/dev/console
exit 0
