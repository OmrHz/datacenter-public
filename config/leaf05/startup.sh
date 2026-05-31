#!/bin/sh
set -eu

sysctl -w net.ipv4.ip_forward=1
sysctl -w net.ipv4.fib_multipath_hash_policy=1
sh -c "sysctl -w net.bridge.bridge-nf-call-iptables=0 2>/dev/null || true"
for dev in eth1 eth2; do
  tc qdisc replace dev "$dev" root handle 1: prio bands 3 2>/dev/null || true
done

add_vxlan_p2p() {
  name="$1"
  vrf="$2"
  local_ip="$3"
  remote_ip="$4"
  vni="$5"
  tunnel_ip="$6"

  ip link del "$name" 2>/dev/null || true
  ip link add "$name" type vxlan id "$vni" local "$local_ip" remote "$remote_ip" dstport 4789 nolearning
  ip link set "$name" master "$vrf"
  ip addr add "$tunnel_ip" dev "$name"
  ip link set "$name" up
}

ip addr add 10.0.0.15/32 dev lo
ip link add VRF_MGMT type vrf table 101
ip link set VRF_MGMT up
ip link add VRF_RECH type vrf table 104
ip link set VRF_RECH up
ip link add vxlan10200 type vxlan id 10200 local 10.0.0.15 dstport 4789 nolearning
ip link set vxlan10200 up
ip link add br200 type bridge
ip link set br200 up
ip link set vxlan10200 master br200
ip link set eth3 master br200
ip link set br200 address 00:00:00:00:00:01
ip link set br200 master VRF_RECH
ip addr add 10.30.0.1/24 dev br200
ip link add vxlan50001 type vxlan id 50001 local 10.0.0.15 dstport 4789 nolearning
ip link set vxlan50001 up
ip link add br50001 type bridge
ip link set br50001 address fe:00:00:0f:00:01
ip link set br50001 up
ip link set vxlan50001 master br50001
ip link set br50001 master VRF_MGMT
ip link add vxlan50004 type vxlan id 50004 local 10.0.0.15 dstport 4789 nolearning
ip link set vxlan50004 up
ip link add br50004 type bridge
ip link set br50004 address fe:00:00:0f:00:04
ip link set br50004 up
ip link set vxlan50004 master br50004
ip link set br50004 master VRF_RECH

add_vxlan_p2p vxp15-l5l1 VRF_RECH 10.0.0.15 10.0.0.11 9015 172.16.15.0/31
ip route replace vrf VRF_RECH 10.10.1.0/24 via 172.16.15.1 dev vxp15-l5l1
ip route replace vrf VRF_RECH 10.10.1.10/32 via 172.16.15.1 dev vxp15-l5l1

add_vxlan_p2p vxp25-l5l2 VRF_RECH 10.0.0.15 10.0.0.12 9025 172.16.25.0/31
ip route replace vrf VRF_RECH 10.10.2.0/24 via 172.16.25.1 dev vxp25-l5l2
ip route replace vrf VRF_RECH 10.10.2.10/32 via 172.16.25.1 dev vxp25-l5l2

add_vxlan_p2p vxp45-l5l4 VRF_RECH 10.0.0.15 10.0.0.14 9045 172.16.45.0/31
ip route replace vrf VRF_RECH 10.50.1.0/24 via 172.16.45.1 dev vxp45-l5l4
