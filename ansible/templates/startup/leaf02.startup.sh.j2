#!/bin/sh
set -eu

sysctl -w net.ipv4.ip_forward=1
sysctl -w net.ipv4.fib_multipath_hash_policy=1
sh -c "sysctl -w net.bridge.bridge-nf-call-iptables=0 2>/dev/null || true"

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

ip addr add 10.0.0.12/32 dev lo
ip link add VRF_MGMT type vrf table 101
ip link set VRF_MGMT up
ip link add VRF_ETUDIANT type vrf table 102
ip link set VRF_ETUDIANT up
ip link add VRF_ENSEIGNANT type vrf table 103
ip link set VRF_ENSEIGNANT up
ip link add vxlan10101 type vxlan id 10101 local 10.0.0.12 dstport 4789 nolearning
ip link set vxlan10101 up
ip link add br101 type bridge
ip link set br101 up
ip link set vxlan10101 master br101
ip link set eth4 master br101
ip link set br101 address 00:00:00:00:00:01
ip link set br101 master VRF_ETUDIANT
ip addr add 10.10.1.1/24 dev br101
ip link add vxlan10102 type vxlan id 10102 local 10.0.0.12 dstport 4789 nolearning
ip link set vxlan10102 up
ip link add br102 type bridge
ip link set br102 up
ip link set vxlan10102 master br102
ip link set eth3 master br102
ip link set br102 address 00:00:00:00:00:01
ip link set br102 master VRF_ENSEIGNANT
ip addr add 10.10.2.1/24 dev br102
ip link add vxlan50001 type vxlan id 50001 local 10.0.0.12 dstport 4789 nolearning
ip link set vxlan50001 up
ip link add br50001 type bridge
ip link set br50001 address fe:00:00:0c:00:01
ip link set br50001 up
ip link set vxlan50001 master br50001
ip link set br50001 master VRF_MGMT
ip link add vxlan50002 type vxlan id 50002 local 10.0.0.12 dstport 4789 nolearning
ip link set vxlan50002 up
ip link add br50002 type bridge
ip link set br50002 address fe:00:00:0c:00:02
ip link set br50002 up
ip link set vxlan50002 master br50002
ip link set br50002 master VRF_ETUDIANT
ip link add vxlan50003 type vxlan id 50003 local 10.0.0.12 dstport 4789 nolearning
ip link set vxlan50003 up
ip link add br50003 type bridge
ip link set br50003 address fe:00:00:0c:00:03
ip link set br50003 up
ip link set vxlan50003 master br50003
ip link set br50003 master VRF_ENSEIGNANT

add_vxlan_p2p vxp25-l2l5 VRF_ENSEIGNANT 10.0.0.12 10.0.0.15 9025 172.16.25.1/31
ip route replace vrf VRF_ENSEIGNANT 10.30.0.10/32 via 172.16.25.0 dev vxp25-l2l5

add_vxlan_p2p vxp27-l2l7 VRF_ENSEIGNANT 10.0.0.12 10.0.0.17 9027 172.16.27.1/31
ip route replace vrf VRF_ENSEIGNANT 10.20.0.10/32 via 172.16.27.0 dev vxp27-l2l7
ip route replace vrf VRF_ENSEIGNANT 10.39.7.10/32 via 172.16.27.0 dev vxp27-l2l7

add_vxlan_p2p vxp28-l2l8 VRF_ENSEIGNANT 10.0.0.12 10.0.0.18 9028 172.16.28.1/31
ip route replace vrf VRF_ENSEIGNANT 10.39.8.10/32 via 172.16.28.0 dev vxp28-l2l8

add_vxlan_p2p vxp42-l2l4 VRF_ENSEIGNANT 10.0.0.12 10.0.0.14 9042 172.16.42.1/31
ip route replace vrf VRF_ENSEIGNANT 10.50.1.0/24 via 172.16.42.0 dev vxp42-l2l4
