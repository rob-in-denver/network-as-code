# H11: iperf3 endpoint, VLAN 100, anycast gateway 172.16.100.1
hostname H11 2>/dev/null
ip link set eth0 mtu 1450
ip address add 172.16.100.11/24 dev eth0
ip link set eth0 up
ip route add default via 172.16.100.1
for a in 172.16.100.128 172.16.100.129 172.16.100.130 172.16.100.131 172.16.100.132 172.16.100.133 172.16.100.134 172.16.100.135; do ip address add $a/24 dev eth0; done
echo "READY" >/dev/console
exit 0
