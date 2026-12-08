# H22: iperf3 endpoint, VLAN 100, anycast gateway 172.16.100.1
hostname H22 2>/dev/null
ip link set eth0 mtu 1450
ip address add 172.16.100.22/24 dev eth0
ip link set eth0 up
ip route add default via 172.16.100.1
for a in 172.16.100.152 172.16.100.153 172.16.100.154 172.16.100.155 172.16.100.156 172.16.100.157 172.16.100.158 172.16.100.159; do ip address add $a/24 dev eth0; done
echo "READY" >/dev/console
exit 0
