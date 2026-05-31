#!/bin/sh
set -eu

ip link add bond0 type bond mode active-backup miimon 100 primary eth1
sh -c "echo active-backup > /sys/class/net/bond0/bonding/mode 2>/dev/null || true"
sh -c "echo 100 > /sys/class/net/bond0/bonding/miimon 2>/dev/null || true"
sh -c "echo eth1 > /sys/class/net/bond0/bonding/primary 2>/dev/null || true"
ip link set eth1 down
ip link set eth2 down
ip link set eth1 master bond0
ip link set eth2 master bond0
ip link set eth1 up
ip link set eth2 up
ip link set bond0 up
sh -c "echo 1 > /sys/class/net/bond0/bonding/all_slaves_active 2>/dev/null || true"
ip addr add 10.39.7.10/24 dev bond0
ip route add 10.0.0.0/8 via 10.39.7.1
ip route add 192.168.0.0/16 via 10.39.7.1
