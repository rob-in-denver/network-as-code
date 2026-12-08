# H31: iperf3 endpoint, VLAN 100, anycast gateway 172.16.100.1
hostname H31 2>/dev/null
ip link set eth0 mtu 1450
ip address add 172.16.100.31/24 dev eth0
ip link set eth0 up
ip route add default via 172.16.100.1
for a in 172.16.100.160 172.16.100.161 172.16.100.162 172.16.100.163 172.16.100.164 172.16.100.165 172.16.100.166 172.16.100.167; do ip address add $a/24 dev eth0; done
echo "READY" >/dev/console
exit 0
