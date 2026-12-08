# H31: iperf3 endpoint, gateway 172.16.30.1 (HSRP group 1, normally CE3A)
hostname H31 2>/dev/null
ip link set eth0 mtu 1450
ip address add 172.16.30.11/24 dev eth0
ip link set eth0 up
ip route add default via 172.16.30.1
echo "READY" >/dev/console
exit 0
