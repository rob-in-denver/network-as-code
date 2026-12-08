# H32: iperf3 endpoint, VLAN 100, anycast gateway 172.16.100.1
hostname H32 2>/dev/null
ip link set eth0 mtu 1450
ip address add 172.16.100.32/24 dev eth0
ip link set eth0 up
ip route add default via 172.16.100.1
for a in 172.16.100.168 172.16.100.169 172.16.100.170 172.16.100.171 172.16.100.172 172.16.100.173 172.16.100.174 172.16.100.175; do ip address add $a/24 dev eth0; done
echo "READY" >/dev/console
exit 0
