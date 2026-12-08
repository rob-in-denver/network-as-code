# H32: iperf3 endpoint on VLAN 100 / VNI 10100
hostname H32 2>/dev/null
ip link set eth0 mtu 1450
ip address add 172.16.100.32/24 dev eth0
ip link set eth0 up
echo "READY" >/dev/console
exit 0
