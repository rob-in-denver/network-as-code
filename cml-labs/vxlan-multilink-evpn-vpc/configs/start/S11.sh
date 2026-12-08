# S11: iperf3 endpoint, VLAN 100, anycast gateway 172.16.100.1
hostname S11 2>/dev/null
ip link set eth0 mtu 1450
ip address add 172.16.100.101/24 dev eth0
ip link set eth0 up
ip route add default via 172.16.100.1
for p in 5201 5202 5203 5204 5205 5206 5207 5208 5209 5210 5211 5212; do iperf3 -s -p $p -D; done
echo "READY" >/dev/console
exit 0
