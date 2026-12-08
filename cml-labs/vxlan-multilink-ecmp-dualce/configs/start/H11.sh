# H11: iperf3 endpoint, gateway 172.16.10.1 (HSRP group 1, normally CE1A)
hostname H11 2>/dev/null
ip link set eth0 mtu 1450
ip address add 172.16.10.11/24 dev eth0
ip link set eth0 up
ip route add default via 172.16.10.1
echo "READY" >/dev/console
exit 0
