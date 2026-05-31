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

ip addr add 10.0.0.18/32 dev lo
ip link add VRF_PROD type vrf table 105
ip link set VRF_PROD up
ip link add VRF_SHARED type vrf table 107
ip link set VRF_SHARED up
ip link add vxlan10398 type vxlan id 10398 local 10.0.0.18 dstport 4789 nolearning
ip link set vxlan10398 up
ip link add br398 type bridge
ip link set br398 up
ip link set vxlan10398 master br398
ip link set eth3 master br398
ip link set br398 address 00:00:00:00:00:01
ip link set br398 master VRF_SHARED
ip addr add 10.39.8.1/24 dev br398
ip link add vxlan10399 type vxlan id 10399 local 10.0.0.18 dstport 4789 nolearning
ip link set vxlan10399 up
ip link add br399 type bridge
ip link set br399 up
ip link set vxlan10399 master br399
ip link set eth6 master br399
ip link set br399 address 00:00:00:00:00:01
ip link set br399 master VRF_SHARED
ip addr add 10.20.0.1/24 dev br399
ip link add vxlan10397 type vxlan id 10397 local 10.0.0.18 dstport 4789 nolearning
ip link set vxlan10397 up
ip link add br397 type bridge
ip link set br397 up
ip link set vxlan10397 master br397
ip link set eth7 master br397
ip link set br397 address 00:00:00:00:00:01
ip link set br397 master VRF_SHARED
ip addr add 10.39.7.1/24 dev br397
ip link add vxlan10310 type vxlan id 10310 local 10.0.0.18 dstport 4789 nolearning
ip link set vxlan10310 up
ip link add br310 type bridge
ip link set br310 up
ip link set vxlan10310 master br310
ip link set eth4 master br310
ip link set br310 address 00:00:00:00:00:01
ip link set br310 master VRF_PROD
ip addr add 10.31.0.1/24 dev br310
ip link add vxlan50005 type vxlan id 50005 local 10.0.0.18 dstport 4789 nolearning
ip link set vxlan50005 up
ip link add br50005 type bridge
ip link set br50005 address fe:00:00:12:00:05
ip link set br50005 up
ip link set vxlan50005 master br50005
ip link set br50005 master VRF_PROD
ip link add vxlan50007 type vxlan id 50007 local 10.0.0.18 dstport 4789 nolearning
ip link set vxlan50007 up
ip link add br50007 type bridge
ip link set br50007 address fe:00:00:12:00:07
ip link set br50007 up
ip link set vxlan50007 master br50007
ip link set br50007 master VRF_SHARED

add_vxlan_p2p vxp18-l8l1 VRF_SHARED 10.0.0.18 10.0.0.11 9018 172.16.18.0/31
ip route replace vrf VRF_SHARED 10.10.1.0/24 via 172.16.18.1 dev vxp18-l8l1
ip route replace vrf VRF_SHARED 10.10.1.10/32 via 172.16.18.1 dev vxp18-l8l1

add_vxlan_p2p vxp28-l8l2 VRF_SHARED 10.0.0.18 10.0.0.12 9028 172.16.28.0/31
ip route replace vrf VRF_SHARED 10.10.2.0/24 via 172.16.28.1 dev vxp28-l8l2
ip route replace vrf VRF_SHARED 10.10.2.10/32 via 172.16.28.1 dev vxp28-l8l2

add_vxlan_p2p vxp48-l8l4 VRF_SHARED 10.0.0.18 10.0.0.14 9048 172.16.48.0/31
ip route replace vrf VRF_SHARED 10.50.1.0/24 via 172.16.48.1 dev vxp48-l8l4
