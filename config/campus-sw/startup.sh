#!/bin/sh
set -eu

ip link add br30 type bridge
ip link add br40 type bridge
for dev in eth1 eth2 eth3; do
  ip link set "$dev" master br30
  ip link set "$dev" up
done
for dev in eth4 eth5 eth6 eth7; do
  if ip link show "$dev" >/dev/null 2>&1; then
    ip link set "$dev" master br40
    ip link set "$dev" up
  fi
done
ip link set br30 up
ip link set br40 up
