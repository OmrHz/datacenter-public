#!/bin/sh
set -eu

sysctl -w net.ipv4.ip_forward=1

ip link add br-edge type bridge
for dev in eth1 eth2 eth3; do
  if ip link show "$dev" >/dev/null 2>&1; then
    ip link set "$dev" master br-edge
    ip link set "$dev" up
  fi
done
ip addr add 172.20.0.1/24 dev br-edge
ip link set br-edge up
