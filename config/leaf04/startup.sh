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

ip addr add 10.0.0.14/32 dev lo
ip link add TRANSIT type vrf table 500
ip link set TRANSIT up
ip link add VRF_MGMT type vrf table 101
ip link set VRF_MGMT up
ip link add VRF_ETUDIANT type vrf table 102
ip link set VRF_ETUDIANT up
ip link add VRF_ENSEIGNANT type vrf table 103
ip link set VRF_ENSEIGNANT up
ip link add VRF_RECH type vrf table 104
ip link set VRF_RECH up
ip link add VRF_PROD type vrf table 105
ip link set VRF_PROD up
ip link add VRF_DMZ type vrf table 106
ip link set VRF_DMZ up
ip link add VRF_SHARED type vrf table 107
ip link set VRF_SHARED up
ip link add br-fw-ha type bridge
ip link set br-fw-ha mtu 9000
ip link set eth5 master br-fw-ha
ip link set eth10 master br-fw-ha
ip link set br-fw-ha master TRANSIT
ip addr add 10.50.1.1/24 dev br-fw-ha
ip link set eth5 up
ip link set eth10 up
ip link set br-fw-ha up
ip link add vxlan10300 type vxlan id 10300 local 10.0.0.14 dstport 4789 nolearning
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
ip link add vxlan50500 type vxlan id 50500 local 10.0.0.14 dstport 4789 nolearning
ip link set vxlan50500 up
ip link add br50500 type bridge
ip link set br50500 address fe:00:00:0e:05:00
ip link set br50500 up
ip link set vxlan50500 master br50500
ip link set br50500 master TRANSIT
ip link add vxlan50001 type vxlan id 50001 local 10.0.0.14 dstport 4789 nolearning
ip link set vxlan50001 up
ip link add br50001 type bridge
ip link set br50001 address fe:00:00:0e:00:01
ip link set br50001 up
ip link set vxlan50001 master br50001
ip link set br50001 master VRF_MGMT
ip link add vxlan50002 type vxlan id 50002 local 10.0.0.14 dstport 4789 nolearning
ip link set vxlan50002 up
ip link add br50002 type bridge
ip link set br50002 address fe:00:00:0e:00:02
ip link set br50002 up
ip link set vxlan50002 master br50002
ip link set br50002 master VRF_ETUDIANT
ip link add vxlan50003 type vxlan id 50003 local 10.0.0.14 dstport 4789 nolearning
ip link set vxlan50003 up
ip link add br50003 type bridge
ip link set br50003 address fe:00:00:0e:00:03
ip link set br50003 up
ip link set vxlan50003 master br50003
ip link set br50003 master VRF_ENSEIGNANT
ip link add vxlan50004 type vxlan id 50004 local 10.0.0.14 dstport 4789 nolearning
ip link set vxlan50004 up
ip link add br50004 type bridge
ip link set br50004 address fe:00:00:0e:00:04
ip link set br50004 up
ip link set vxlan50004 master br50004
ip link set br50004 master VRF_RECH
ip link add vxlan50005 type vxlan id 50005 local 10.0.0.14 dstport 4789 nolearning
ip link set vxlan50005 up
ip link add br50005 type bridge
ip link set br50005 address fe:00:00:0e:00:05
ip link set br50005 up
ip link set vxlan50005 master br50005
ip link set br50005 master VRF_PROD
ip link add vxlan50006 type vxlan id 50006 local 10.0.0.14 dstport 4789 nolearning
ip link set vxlan50006 up
ip link add br50006 type bridge
ip link set br50006 address fe:00:00:0e:00:06
ip link set br50006 up
ip link set vxlan50006 master br50006
ip link set br50006 master VRF_DMZ
ip link add vxlan50007 type vxlan id 50007 local 10.0.0.14 dstport 4789 nolearning
ip link set vxlan50007 up
ip link add br50007 type bridge
ip link set br50007 address fe:00:00:0e:00:07
ip link set br50007 up
ip link set vxlan50007 master br50007
ip link set br50007 master VRF_SHARED
ip link add trdmz-t type veth peer name trdmz-d
ip link set trdmz-t master TRANSIT
ip link set trdmz-d master VRF_DMZ
ip addr add 172.16.44.0/31 dev trdmz-t
ip addr add 172.16.44.1/31 dev trdmz-d
ip link set trdmz-t up
ip link set trdmz-d up
ip route replace vrf TRANSIT 10.40.0.0/23 via 172.16.44.1 dev trdmz-t
ip route replace vrf TRANSIT 10.40.0.10/32 via 172.16.44.1 dev trdmz-t
ip route replace vrf TRANSIT 10.40.1.10/32 via 172.16.44.1 dev trdmz-t
ip route replace vrf VRF_DMZ 10.50.1.0/24 via 172.16.44.0 dev trdmz-d

add_vxlan_p2p vxp34-l4l3 VRF_DMZ 10.0.0.14 10.0.0.13 9034 172.16.34.1/31
ip route replace vrf VRF_DMZ 10.20.0.10/32 via 172.16.34.0 dev vxp34-l4l3

add_vxlan_p2p vxp45-l4l5 TRANSIT 10.0.0.14 10.0.0.15 9045 172.16.45.1/31
ip route replace vrf TRANSIT 10.30.0.10/32 via 172.16.45.0 dev vxp45-l4l5

add_vxlan_p2p vxp41-l4l1 TRANSIT 10.0.0.14 10.0.0.11 9041 172.16.41.0/31
ip route replace vrf TRANSIT 10.10.1.0/24 via 172.16.41.1 dev vxp41-l4l1
ip route replace vrf TRANSIT 10.10.1.10/32 via 172.16.41.1 dev vxp41-l4l1

add_vxlan_p2p vxp42-l4l2 TRANSIT 10.0.0.14 10.0.0.12 9042 172.16.42.0/31
ip route replace vrf TRANSIT 10.10.2.0/24 via 172.16.42.1 dev vxp42-l4l2
ip route replace vrf TRANSIT 10.10.2.10/32 via 172.16.42.1 dev vxp42-l4l2

add_vxlan_p2p vxp47-l4l7 TRANSIT 10.0.0.14 10.0.0.17 9047 172.16.47.1/31
ip route replace vrf TRANSIT 10.20.0.10/32 via 172.16.47.0 dev vxp47-l4l7
ip route replace vrf TRANSIT 10.39.7.10/32 via 172.16.47.0 dev vxp47-l4l7

add_vxlan_p2p vxp48-l4l8 TRANSIT 10.0.0.14 10.0.0.18 9048 172.16.48.1/31
ip route replace vrf TRANSIT 10.39.8.10/32 via 172.16.48.0 dev vxp48-l4l8
