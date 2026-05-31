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

ip addr add 10.0.0.11/32 dev lo
ip link add VRF_MGMT type vrf table 101
ip link set VRF_MGMT up
ip link add VRF_ETUDIANT type vrf table 102
ip link set VRF_ETUDIANT up
ip link add VRF_ENSEIGNANT type vrf table 103
ip link set VRF_ENSEIGNANT up
ip link add vxlan10101 type vxlan id 10101 local 10.0.0.11 dstport 4789 nolearning
ip link set vxlan10101 up
ip link add br101 type bridge
ip link set br101 up
ip link set vxlan10101 master br101
ip link set eth3 master br101
ip link set br101 address 00:00:00:00:00:01
ip link set br101 master VRF_ETUDIANT
ip addr add 10.10.1.1/24 dev br101
ip link add vxlan10102 type vxlan id 10102 local 10.0.0.11 dstport 4789 nolearning
ip link set vxlan10102 up
ip link add br102 type bridge
ip link set br102 up
ip link set vxlan10102 master br102
ip link set eth4 master br102
ip link set br102 address 00:00:00:00:00:01
ip link set br102 master VRF_ENSEIGNANT
ip addr add 10.10.2.1/24 dev br102
ip link add vxlan50001 type vxlan id 50001 local 10.0.0.11 dstport 4789 nolearning
ip link set vxlan50001 up
ip link add br50001 type bridge
ip link set br50001 address fe:00:00:0b:00:01
ip link set br50001 up
ip link set vxlan50001 master br50001
ip link set br50001 master VRF_MGMT
ip link add vxlan50002 type vxlan id 50002 local 10.0.0.11 dstport 4789 nolearning
ip link set vxlan50002 up
ip link add br50002 type bridge
ip link set br50002 address fe:00:00:0b:00:02
ip link set br50002 up
ip link set vxlan50002 master br50002
ip link set br50002 master VRF_ETUDIANT
ip link add vxlan50003 type vxlan id 50003 local 10.0.0.11 dstport 4789 nolearning
ip link set vxlan50003 up
ip link add br50003 type bridge
ip link set br50003 address fe:00:00:0b:00:03
ip link set br50003 up
ip link set vxlan50003 master br50003
ip link set br50003 master VRF_ENSEIGNANT

add_vxlan_p2p vxp41-l1l4 VRF_ETUDIANT 10.0.0.11 10.0.0.14 9041 172.16.41.1/31
ip route replace vrf VRF_ETUDIANT 10.50.1.0/24 via 172.16.41.0 dev vxp41-l1l4

add_vxlan_p2p vxp15-l1l5 VRF_ETUDIANT 10.0.0.11 10.0.0.15 9015 172.16.15.1/31
ip route replace vrf VRF_ETUDIANT 10.30.0.10/32 via 172.16.15.0 dev vxp15-l1l5

add_vxlan_p2p vxp17-l1l7 VRF_ETUDIANT 10.0.0.11 10.0.0.17 9017 172.16.17.1/31
ip route replace vrf VRF_ETUDIANT 10.20.0.10/32 via 172.16.17.0 dev vxp17-l1l7
ip route replace vrf VRF_ETUDIANT 10.39.7.10/32 via 172.16.17.0 dev vxp17-l1l7

add_vxlan_p2p vxp18-l1l8 VRF_ETUDIANT 10.0.0.11 10.0.0.18 9018 172.16.18.1/31
ip route replace vrf VRF_ETUDIANT 10.39.8.10/32 via 172.16.18.0 dev vxp18-l1l8
