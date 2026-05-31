#!/bin/sh
set -eu

sysctl -w net.ipv4.ip_forward=1
sysctl -w net.ipv4.fib_multipath_hash_policy=1
sh -c "sysctl -w net.bridge.bridge-nf-call-iptables=0 2>/dev/null || true"
ip addr add 10.0.0.16/32 dev lo
ip link add VRF_MGMT type vrf table 101
ip link set VRF_MGMT up
ip link add VRF_RECH type vrf table 104
ip link set VRF_RECH up
ip link add vxlan10200 type vxlan id 10200 local 10.0.0.16 dstport 4789 nolearning
ip link set vxlan10200 up
ip link add br200 type bridge
ip link set br200 up
ip link set vxlan10200 master br200
ip link set eth3 master br200
ip link set br200 address 00:00:00:00:00:01
ip link set br200 master VRF_RECH
ip addr add 10.30.0.1/24 dev br200
ip link add vxlan50001 type vxlan id 50001 local 10.0.0.16 dstport 4789 nolearning
ip link set vxlan50001 up
ip link add br50001 type bridge
ip link set br50001 address fe:00:00:10:00:01
ip link set br50001 up
ip link set vxlan50001 master br50001
ip link set br50001 master VRF_MGMT
ip link add vxlan50004 type vxlan id 50004 local 10.0.0.16 dstport 4789 nolearning
ip link set vxlan50004 up
ip link add br50004 type bridge
ip link set br50004 address fe:00:00:10:00:04
ip link set br50004 up
ip link set vxlan50004 master br50004
ip link set br50004 master VRF_RECH
