# H12: iperf3 endpoint, VLAN 100, anycast gateway 172.16.100.1
hostname H12 2>/dev/null
ip link set eth0 mtu 1450
ip address add 172.16.100.12/24 dev eth0
ip link set eth0 up
ip route add default via 172.16.100.1
for a in 172.16.100.136 172.16.100.137 172.16.100.138 172.16.100.139 172.16.100.140 172.16.100.141 172.16.100.142 172.16.100.143; do ip address add $a/24 dev eth0; done
echo "READY" >/dev/console
exit 0
