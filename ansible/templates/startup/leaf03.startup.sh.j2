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

ip addr add 10.0.0.13/32 dev lo
ip link add VRF_PROD type vrf table 105
ip link set VRF_PROD up
ip link add VRF_SHARED type vrf table 107
ip link set VRF_SHARED up
ip link add VRF_DMZ type vrf table 106
ip link set VRF_DMZ up
ip link add vxlan10300 type vxlan id 10300 local 10.0.0.13 dstport 4789 nolearning
ip link set vxlan10300 up
ip link add br300 type bridge
ip link set br300 up
ip link set vxlan10300 master br300
ip link set eth3 master br300
ip link set eth4 master br300
ip link set br300 address 00:00:00:00:00:01
ip link set br300 master VRF_DMZ
ip addr add 10.40.0.1/24 dev br300
ip addr add 10.40.1.1/24 dev br300
ip link add vxlan50005 type vxlan id 50005 local 10.0.0.13 dstport 4789 nolearning
ip link set vxlan50005 up
ip link add br50005 type bridge
ip link set br50005 address fe:00:00:0d:00:05
ip link set br50005 up
ip link set vxlan50005 master br50005
ip link set br50005 master VRF_PROD
ip link add vxlan50007 type vxlan id 50007 local 10.0.0.13 dstport 4789 nolearning
ip link set vxlan50007 up
ip link add br50007 type bridge
ip link set br50007 address fe:00:00:0d:00:07
ip link set br50007 up
ip link set vxlan50007 master br50007
ip link set br50007 master VRF_SHARED
ip link add vxlan50006 type vxlan id 50006 local 10.0.0.13 dstport 4789 nolearning
ip link set vxlan50006 up
ip link add br50006 type bridge
ip link set br50006 address fe:00:00:0d:00:06
ip link set br50006 up
ip link set vxlan50006 master br50006
ip link set br50006 master VRF_DMZ

add_vxlan_p2p vxp13-l3l1 VRF_SHARED 10.0.0.13 10.0.0.11 9013 172.16.13.0/31
ip route replace vrf VRF_SHARED 10.10.1.0/24 via 172.16.13.1 dev vxp13-l3l1
ip route replace vrf VRF_SHARED 10.10.1.10/32 via 172.16.13.1 dev vxp13-l3l1

add_vxlan_p2p vxp34-l3l4 VRF_SHARED 10.0.0.13 10.0.0.14 9034 172.16.34.0/31
ip route replace vrf VRF_SHARED 10.40.0.0/23 via 172.16.34.1 dev vxp34-l3l4
ip route replace vrf VRF_SHARED 10.40.0.10/32 via 172.16.34.1 dev vxp34-l3l4
ip route replace vrf VRF_SHARED 10.40.1.10/32 via 172.16.34.1 dev vxp34-l3l4

add_vxlan_p2p vxp43-l3l4 VRF_SHARED 10.0.0.13 10.0.0.14 9043 172.16.43.0/31
ip route replace vrf VRF_SHARED 10.50.1.0/24 via 172.16.43.1 dev vxp43-l3l4
