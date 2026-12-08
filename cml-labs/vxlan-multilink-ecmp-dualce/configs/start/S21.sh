# S21: iperf3 endpoint, gateway 172.16.102.1
hostname S21 2>/dev/null
ip link set eth0 mtu 1450
ip address add 172.16.102.21/24 dev eth0
ip link set eth0 up
ip route add default via 172.16.102.1
for p in 5201 5202 5203 5204 5205 5206 5207 5208 5209 5210 5211 5212; do iperf3 -s -p $p -D; done
echo "READY" >/dev/console
exit 0
