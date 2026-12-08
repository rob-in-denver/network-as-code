# H22: iperf3 endpoint, gateway 172.16.20.254 (HSRP group 2, normally CE2B)
hostname H22 2>/dev/null
ip link set eth0 mtu 1450
ip address add 172.16.20.12/24 dev eth0
ip link set eth0 up
ip route add default via 172.16.20.254
echo "READY" >/dev/console
exit 0
